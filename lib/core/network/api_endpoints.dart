class ApiEndpoints {
  static const String baseUrl = 'https://taskmanager.uat-lplusltd.com';

  // Task Endpoints
  static String tasks([String? uid]) =>
      '/tasks/${uid != null ? '?user_id=$uid' : ''}';
  static String listTasks(
          {required String uid, int skip = 0, int limit = 100}) =>
      '/tasks/?user_id=$uid&skip=$skip&limit=$limit';
  static String taskById(int id, String uid) => '/tasks/$id?user_id=$uid';
}
