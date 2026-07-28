import 'package:dio/dio.dart';
import 'package:isar_community/isar.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../models/create_job_request.dart';
import 'job_dto.dart';
import 'job_cache.dart';
import '../models/job.dart';
import '../core/isar_provider.dart';
import 'api_result.dart';
import 'dio_provider.dart';

part 'jobs_repository.g.dart';

@riverpod
JobsRepository jobsRepository(Ref ref) {
  return JobsRepository(
    dio: ref.watch(dioProvider),
    isar: ref.watch(isarProvider),
  );
}

class JobsRepository {
  final Dio _dio;
  final Isar _isar;

  const JobsRepository({required Dio dio, required Isar isar})
      : _dio = dio,
        _isar = isar;

  Future<List<Job>> getCachedJobs() async {
    final cached = await _isar.jobCaches.where().findAll();
    return cached.map(_toDomain).toList();
  }

  Future<ApiResult<List<Job>>> getJobs({
    String? companyId,
    bool includeInactive = false,
  }) async {
    try {
      final response = await _dio.get(
        'jobs',
        queryParameters: {
          if (companyId != null) 'companyId': companyId,
          if (includeInactive) 'includeInactive': includeInactive,
        },
      );
      final body = response.data as Map<String, dynamic>;
      final (:jobs, :totalCount) = _parseJobsResponse(body);

      // Only overwrite the shared cache for the default (job-seeker) fetch.
      // An employer's own dashboard fetch is a narrower slice of data and
      // shouldn't clobber the general jobs cache used for offline browsing.
      if (companyId == null) {
        await _isar.writeTxn(() async {
          await _isar.jobCaches.clear();
          await _isar.jobCaches.putAll(jobs.map(_toCache).toList());
        });
      }

      return Success(jobs);
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;

      if (statusCode == null) {
        return switch (e.type) {
          DioExceptionType.connectionError => const NetworkFailure(
              'Unable to reach the server. Please check your network connection.'),
          DioExceptionType.connectionTimeout ||
          DioExceptionType.receiveTimeout =>
          const NetworkFailure('The connection timed out. Please try again.'),
          _ => const UnknownFailure('Something went wrong while fetching jobs.'),
        };
      }

      return switch (statusCode) {
        401 => const ServerFailure('Your session has expired. Please log in again.', 401),
        404 => const ServerFailure('No jobs were found.', 404),
        503 => const ServerFailure(
            'The server is temporarily unavailable. Please try again shortly.', 503),
        _ => ServerFailure('The server returned an error (status $statusCode).', statusCode),
      };
    } catch (e) {
      return const UnknownFailure('Something went wrong. Please try again.');
    }
  }

  ({List<Job> jobs, int totalCount}) _parseJobsResponse(Map<String, dynamic> body) {
    final data = body['data'] as List;
    final jobs = data
        .map((json) => JobDto.fromJson(json as Map<String, dynamic>))
        .map(Job.fromDto)
        .toList();
    final totalCount = body['totalCount'] as int;
    return (jobs: jobs, totalCount: totalCount);
  }

  Job _toDomain(JobCache cache) => cache.toDomain();

  JobCache _toCache(Job job) => JobCache.fromDomain(job);

  Future<ApiResult<Job>> createJob(CreateJobRequest request) async {
    try {
      final response = await _dio.post('jobs', data: request.toJson());

      if (response.statusCode == 201) {
        final dto = JobDto.fromJson(response.data as Map<String, dynamic>);
        return Success(Job.fromDto(dto));
      }

      return const ServerFailure('Unexpected response from server.', 0);
    } on DioException catch (e) {
      final statusCode = e.response?.statusCode;
      if (statusCode == 400) {
        return ServerFailure(
          'Please check the listing details and try again.',
          400,
        );
      }
      if (statusCode == 401) {
        return const ServerFailure('Session expired. Please log in again.', 401);
      }
      return switch (e.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.sendTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.connectionError =>
            NetworkFailure('No internet connection. Please check your network.'),
        _ => ServerFailure('The server returned an error.', statusCode ?? 0),
      };
    } catch (e) {
      return UnknownFailure('An unexpected error occurred: $e');
    }
  }
}
