import 'package:dio/dio.dart';
import 'package:osp_broker_admin/core/infrastructure/base_api_service.dart';

import '../../domain/forum_models.dart';
import '../../domain/poll_analytics_model.dart';

class ForumRepository {
  final BaseApiService _apiService;

  ForumRepository(this._apiService);

  Future<List<Forum>> fetchAllForums() async {
    final response = await _apiService.get('/forum');
    final forumsData = response.data['data']['forums'];

    // Handle different response structures
    if (forumsData is List) {
      final forums = forumsData
          .map((json) => Forum.fromJson(json as Map<String, dynamic>))
          .toList();
      return forums;
    } else if (forumsData is Map<String, dynamic>) {
      // If it's a single forum object, wrap it in a list
      final forums = [Forum.fromJson(forumsData)];
      return forums;
    } else {
      throw Exception('Unexpected forums data type: ${forumsData.runtimeType}');
    }
  }

  Future<List<Category>> fetchAllCategories() async {
    final response = await _apiService.get('/forum/categories');
    final categoriesData = response.data['data']['categories'];

    // Handle different response structures
    if (categoriesData is List) {
      final categories = categoriesData
          .map((json) => Category.fromJson(json as Map<String, dynamic>))
          .toList();
      return categories;
    } else if (categoriesData is Map<String, dynamic>) {
      // If it's a single category object, wrap it in a list
      final categories = [Category.fromJson(categoriesData)];
      return categories;
    } else {
      throw Exception(
          'Unexpected categories data type: ${categoriesData.runtimeType}');
    }
  }

  Future<List<Topic>> fetchAllTopics({required String forumId}) async {
    final response = await _apiService
        .get('/forum/topics', queryParameters: {'forumId': forumId});
    final topicsData = response.data['data']['topics'];

    // Handle the nested structure: { pinnedTopics: [...], remainingTopics: [...] }
    if (topicsData is Map<String, dynamic>) {
      final pinnedTopics = topicsData['pinnedTopics'] as List<dynamic>? ?? [];
      final remainingTopics =
          topicsData['remainingTopics'] as List<dynamic>? ?? [];

      // Combine both lists
      final allTopics = [...pinnedTopics, ...remainingTopics];

      final topics = allTopics.map((json) {
        final jsonMap = json as Map<String, dynamic>;
        // Ensure comments is always a list
        if (jsonMap['comments'] != null && jsonMap['comments'] is! List) {
          jsonMap['comments'] = [jsonMap['comments']];
        } else if (jsonMap['comments'] == null) {
          jsonMap['comments'] = [];
        }
        return Topic.fromJson(jsonMap);
      }).toList();
      return topics;
    } else if (topicsData is List) {
      // Fallback for direct list format
      final topics = topicsData.map((json) {
        final jsonMap = json as Map<String, dynamic>;
        // Ensure comments is always a list
        if (jsonMap['comments'] != null && jsonMap['comments'] is! List) {
          jsonMap['comments'] = [jsonMap['comments']];
        } else if (jsonMap['comments'] == null) {
          jsonMap['comments'] = [];
        }
        return Topic.fromJson(jsonMap);
      }).toList();
      return topics;
    } else {
      throw Exception('Unexpected topics data type: ${topicsData.runtimeType}');
    }
  }

  Future<Topic?> fetchTopicById(String topicId) async {
    final response = await _apiService.get('/forum/topic/$topicId');
    final raw = response.data;
    final data = (raw is Map) ? raw['data'] : null;
    final topicPayload = (data is Map) ? data['topic'] : null;
    if (topicPayload is Map) {
      return Topic.fromJson(Map<String, dynamic>.from(topicPayload));
    }
    return null;
  }

  // Announcements
  // API: no channelId = common only; channelId = that channel only.
  Future<List<Announcement>> fetchAllAnnouncements({String? channelId}) async {
    final response = await _apiService.get('/announcement',
        queryParameters: channelId == null ? null : {'channelId': channelId});
    final announcementsData = response.data['data'];

    // Handle different response structures
    if (announcementsData is List) {
      return announcementsData
          .map((json) => Announcement.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (announcementsData is Map<String, dynamic>) {
      // If it's a single announcement object, wrap it in a list
      return [Announcement.fromJson(announcementsData)];
    } else {
      throw Exception(
          'Unexpected announcements data type: ${announcementsData.runtimeType}');
    }
  }

  Future<Announcement> createAnnouncement({
    required String title,
    required String description,
    String? channelId, // null = common announcement
  }) async {
    final response = await _apiService.post(
      '/announcement',
      requireAuth: true,
      data: {
        'title': title,
        'description': description,
        if (channelId != null) 'channelId': channelId,
      },
    );
    return Announcement.fromJson(response.data['data']);
  }

  Future<void> deleteAnnouncement(String id) async {
    await _apiService.delete(
      '/announcement/$id',
      requireAuth: true,
    );
  }

  // Events
  Future<List<Event>> fetchAllEvents() async {
    final response = await _apiService.get('/event');
    final eventsData = response.data['data'];

    // Handle different response structures
    if (eventsData is List) {
      return eventsData
          .map((json) => Event.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (eventsData is Map<String, dynamic>) {
      // If it's a single event object, wrap it in a list
      return [Event.fromJson(eventsData)];
    } else {
      throw Exception('Unexpected events data type: ${eventsData.runtimeType}');
    }
  }

  Future<Event> createEvent({
    required String title,
    required String description,
    required String date,
  }) async {
    final response = await _apiService.post(
      '/event',
      requireAuth: true,
      data: {
        'title': title,
        'description': description,
        'date': date,
      },
    );
    return Event.fromJson(response.data['data']['event']);
  }

  Future<void> deleteEvent(String eventId) async {
    await _apiService.delete(
      '/event/$eventId',
      requireAuth: true,
    );
  }

  // Polls
  Future<List<Poll>> fetchAllPolls() async {
    final response = await _apiService.get('/poll');
    final pollsData = response.data['data'];

    // Handle different response structures
    if (pollsData is List) {
      return pollsData
          .map((json) => Poll.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (pollsData is Map<String, dynamic>) {
      // If it's a single poll object, wrap it in a list
      return [Poll.fromJson(pollsData)];
    } else {
      throw Exception('Unexpected polls data type: ${pollsData.runtimeType}');
    }
  }

  Future<List<Channel>> fetchChannels() async {
    final response =
        await _apiService.get('/forum/channels', queryParameters: {'archived': 'true'});
    final channelsData = response.data['data']['channels'];

    if (channelsData is List) {
      return channelsData
          .map((json) => Channel.fromJson(json as Map<String, dynamic>))
          .toList();
    } else if (channelsData is Map<String, dynamic>) {
      return [Channel.fromJson(channelsData)];
    } else {
      throw Exception(
          'Unexpected channels data type: ${channelsData.runtimeType}');
    }
  }

  Future<void> createChannel({
    required String name,
    required String description,
    required List<int> allowedLevels,
  }) async {
    await _apiService.post('/forum/channels', requireAuth: true, data: {
      'name': name,
      'description': description,
      'allowedLevels': allowedLevels,
    });
  }

  Future<void> updateChannel(String id, Map<String, dynamic> data) async {
    await _apiService.put('/forum/channels/$id', requireAuth: true, data: data);
  }

  Future<void> archiveTopic(String topicId, bool archived) async {
    await _apiService.post('/forum/topic/$topicId/archive',
        requireAuth: true, data: {'archived': archived});
  }

  // Category CRUD
  Future<Category> updateCategory(
    String id, {
    required Map<String, dynamic> data,
  }) async {
    final response = await _apiService.put(
      '/forum/category/$id',
      data: data,
      requireAuth: true,
    );
    return Category.fromJson(response.data['data']['Category']);
  }

  Future<void> deleteCategory(String id) async {
    await _apiService.delete(
      '/forum/category/$id',
      requireAuth: true,
    );
  }

  /// Uploads a category icon image and returns its hosted URL.
  /// The field name must be `icon` to match the backend multer config.
  Future<String> uploadCategoryIcon({
    required List<int> bytes,
    required String fileName,
  }) async {
    // dio on web defaults to application/octet-stream when no contentType is
    // given; set it explicitly from the extension so S3 stores the right MIME
    // and the backend file filter accepts it.
    final ext = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    const extToMime = {
      'jpg': 'jpeg',
      'jpeg': 'jpeg',
      'png': 'png',
      'gif': 'gif',
      'webp': 'webp',
    };
    final subtype = extToMime[ext] ?? 'png';
    final formData = FormData.fromMap({
      'icon': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType('image', subtype),
      ),
    });
    final response = await _apiService.post(
      '/forum/category/upload-icon',
      data: formData,
      requireAuth: true,
    );
    return response.data['data']['url'] as String;
  }

  // Forum CRUD
  Future<Forum> updateForum({
    required String forumId,
    required String title,
    required String description,
  }) async {
    final response = await _apiService.put(
      '/forum/$forumId',
      requireAuth: true,
      data: {
        'title': title,
        'description': description,
      },
    );
    return Forum.fromJson(response.data['data']['forum']);
  }

  Future<void> deleteForum({required String forumId}) async {
    final response = await _apiService.delete(
      '/forum/$forumId',
      requireAuth: true,
    );
    if (response.data is Map &&
        response.data['message'] == 'unauthorized access') {
      throw Exception('unauthorized access');
    }
  }

  Future<Poll> createPoll({
    required String question,
    required List<String> options,
  }) async {
    final response = await _apiService.post(
      '/poll',
      requireAuth: true,
      data: {
        'question': question,
        'options': options,
      },
    );
    return Poll.fromJson(response.data['data']['poll']);
  }

  Future<void> deletePoll(String pollId) async {
    await _apiService.delete('/poll/$pollId', requireAuth: true);
  }

  Future<PollAnalytics> fetchPollAnalytics(String pollId) async {
    final response = await _apiService.get(
      '/poll/analytics/$pollId',
      requireAuth: true,
    );
    return PollAnalytics.fromJson(response.data['data']);
  }

  // Comments
  Future<List<Comment>> fetchCommentsForTopic(String topicId) async {
    final response = await _apiService.get('/forum/comments/$topicId');
    final responseData = response.data;

    if (responseData['success'] == true) {
      final commentsData = responseData['data']['comment'] as List;
      return commentsData
          .map((json) => Comment.fromJson(json as Map<String, dynamic>))
          .toList();
    } else {
      throw Exception('Failed to fetch comments: ${responseData['message']}');
    }
  }

  Future<void> deleteComment(String commentId) async {
    await _apiService.delete(
      '/forum/comment/$commentId',
      requireAuth: true,
    );
  }

  // Topic moderation
  Future<void> closeTopic(String topicId) async {
    await _apiService.post(
      '/forum/topic/closeTopic/$topicId',
      requireAuth: true,
    );
  }

  Future<void> deleteTopic(String topicId) async {
    await _apiService.delete(
      '/forum/topic/$topicId',
      requireAuth: true,
    );
  }
}
