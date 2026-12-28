/// Relative paths are verified against the supplied LMS Swagger documentation.
abstract final class Endpoints {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://jobs-task-api.bornocode.com/api/v1',
  );
  static const webSocketUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'wss://jobs-task-api.bornocode.com/ws',
  );

  static const login = '/auth/login';
  static const register = '/auth/register';
  static const refresh = '/auth/refresh';
  static const logout = '/auth/logout';
  static const logoutAll = '/auth/logout-all';
  static const sessions = '/auth/sessions';
  static String session(String id) => '/auth/sessions/${_id(id)}';
  static const forgotPassword = '/auth/forgot-password';
  static const resetPassword = '/auth/reset-password';
  static const google = '/auth/google';
  static const me = '/me';
  static const changePassword = '/me/password';
  static const device = '/me/device';
  static const users = '/users';
  static String user(String id) => '/users/${_id(id)}';
  static const courses = '/courses';
  static String course(String id) => '/courses/${_id(id)}';
  static String courseStatus(String id) => '${course(id)}/status';
  static String lessons(String courseId) => '${course(courseId)}/lessons';
  static String lessonOrder(String courseId) => '${lessons(courseId)}/order';
  static String lesson(String id) => '/lessons/${_id(id)}';
  static String playback(String id) => '${lesson(id)}/playback';
  static String lessonProgress(String id) => '${lesson(id)}/progress';
  static String courseProgress(String id) => '${course(id)}/progress';
  static String enroll(String id) => '${course(id)}/enroll';
  static String courseStudents(String id) => '${course(id)}/students';
  static const myCourses = '/me/courses';
  static const notes = '/notes';
  static String note(String id) => '/notes/${_id(id)}';
  static String messages(String courseId) => '${course(courseId)}/messages';
  static String message(String id) => '/messages/${_id(id)}';
  static String quizzes(String courseId) => '${course(courseId)}/quizzes';
  static String quiz(String id) => '/quizzes/${_id(id)}';
  static String quizQuestions(String id) => '${quiz(id)}/questions';
  static String quizResults(String id) => '${quiz(id)}/results';
  static String quizAttempts(String id) => '${quiz(id)}/attempts';
  static String attempt(String id) => '/attempts/${_id(id)}';
  static String attemptAnswers(String id) => '${attempt(id)}/answers';
  static String submitAttempt(String id) => '${attempt(id)}/submit';
  static String assignments(String courseId) =>
      '${course(courseId)}/assignments';
  static String assignment(String id) => '/assignments/${_id(id)}';
  static String submission(String id) => '${assignment(id)}/submission';
  static String submissions(String id) => '${assignment(id)}/submissions';
  static String grade(String id) => '/submissions/${_id(id)}/grade';
  static const media = '/media';
  static String mediaItem(String id) => '/media/${_id(id)}';
  static String mediaHls(String id) => '${mediaItem(id)}/hls';
  static String mediaStream(String id) => '${mediaItem(id)}/stream';
  static String reviews(String id) => '${course(id)}/reviews';
  static String review(String id) => '${course(id)}/review';
  static String deleteReview(String id) => '/reviews/${_id(id)}';
  static String bookmark(String id) => '${course(id)}/bookmark';
  static const myBookmarks = '/me/bookmarks';
  static String certificate(String id) => '${course(id)}/certificate';
  static const myCertificates = '/me/certificates';
  static String certificatePdf(String id) => '/certificates/${_id(id)}/pdf';
  static String verifyCertificate(String serial) =>
      '/certificates/verify/${_id(serial)}';
  static String checkout(String id) => '${course(id)}/checkout';
  static String order(String id) => '/orders/${_id(id)}';
  static const myOrders = '/me/orders';
  static const notifications = '/notifications';
  static const unreadCount = '/notifications/unread-count';
  static const readAllNotifications = '/notifications/read-all';
  static String readNotification(String id) => '/notifications/${_id(id)}/read';
  static const dashboard = '/dashboard';
  static const syncPull = '/sync/pull';
  static const syncPush = '/sync/push';
  static const health = '/health';

  static String _id(String value) => Uri.encodeComponent(value);
}
