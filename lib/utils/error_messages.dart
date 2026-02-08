/// Converts technical errors into user-friendly messages.
class ErrorMessages {
  ErrorMessages._();

  static String auth(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials') ||
        lower.contains('invalid email') ||
        lower.contains('invalid password') ||
        lower.contains('invalid otp') ||
        lower.contains('bad request')) {
      return 'Email or password is incorrect. Please check and try again.';
    }
    if (lower.contains('email not confirmed') ||
        lower.contains('email_not_confirmed')) {
      return 'Please check your email and confirm your account before signing in.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('user already exists') ||
        lower.contains('already registered')) {
      return 'An account with this email already exists. Try signing in instead.';
    }
    if (lower.contains('email rate limit') || lower.contains('rate limit')) {
      return 'Too many attempts. Please wait a few minutes and try again.';
    }
    if (lower.contains('network') ||
        lower.contains('connection') ||
        lower.contains('socket') ||
        lower.contains('timeout') ||
        lower.contains('failed host lookup')) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (lower.contains('invalid api key') ||
        lower.contains('jwt') ||
        lower.contains('unauthorized')) {
      return 'App configuration error. Please contact support.';
    }
    return 'Something went wrong. Please try again.';
  }

  static String generic(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('network') ||
        lower.contains('connection') ||
        lower.contains('socket') ||
        lower.contains('timeout')) {
      return 'No internet connection. Please check your network and try again.';
    }
    if (lower.contains('permission') || lower.contains('forbidden')) {
      return 'You don\'t have permission to do this.';
    }
    return 'Something went wrong. Please try again.';
  }
}
