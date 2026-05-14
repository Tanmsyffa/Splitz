class AuthState {
  const AuthState({
    required this.isAuthenticated,
    required this.email,
    required this.userId,
    required this.username,
    required this.splitzId,
    required this.isLoading,
    required this.isInitializing,
    required this.errorMessage,
  });

  const AuthState.unauthenticated()
      : isAuthenticated = false,
        email = null,
        userId = null,
        username = null,
        splitzId = null,
        isLoading = false,
        isInitializing = true,
        errorMessage = null;

  final bool isAuthenticated;
  final String? email;
  final String? userId;
  final String? username;
  final String? splitzId;
  final bool isLoading;
  final bool isInitializing;
  final String? errorMessage;

  AuthState copyWith({
    bool? isAuthenticated,
    String? email,
    bool clearEmail = false,
    String? userId,
    String? username,
    String? splitzId,
    bool clearUser = false,
    bool? isLoading,
    bool? isInitializing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      email: clearEmail ? null : (email ?? this.email),
      userId: clearUser ? null : (userId ?? this.userId),
      username: clearUser ? null : (username ?? this.username),
      splitzId: clearUser ? null : (splitzId ?? this.splitzId),
      isLoading: isLoading ?? this.isLoading,
      isInitializing: isInitializing ?? this.isInitializing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
