// lib/features/auth/login_screen.dart

import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/auth_models.dart';
import '../../core/models/user_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/error_widget.dart';
import 'auth_repository.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _otpController = TextEditingController();

  bool _isRegisterMode = false;
  bool _isOtpMode = false;
  final String _selectedRole = 'EMPLOYEE';
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  AppError? _error;

  String _pendingEmail = '';
  String _pendingPassword = '';
  int _resendCountdown = 0;
  Timer? _countdownTimer;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _otpController.dispose();
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer([int seconds = 60]) {
    _countdownTimer?.cancel();
    setState(() => _resendCountdown = seconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCountdown <= 1) {
        timer.cancel();
        setState(() => _resendCountdown = 0);
      } else {
        setState(() => _resendCountdown--);
      }
    });
  }

  void _toggleMode() {
    setState(() {
      _isRegisterMode = !_isRegisterMode;
      _isOtpMode = false;
      _error = null;
      _formKey.currentState?.reset();
    });
  }

  void _backToCredentials() {
    setState(() {
      _isOtpMode = false;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final repo = ref.read(authRepositoryProvider);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    try {
      if (_isRegisterMode) {
        // ── Register flow ──
        final regResponse = await repo.register(
          RegisterRequest(
            email: email,
            password: password,
            role: _selectedRole,
          ),
        );

        _pendingEmail = email;
        _pendingPassword = password;

        if (regResponse.emailVerified) {
          // If pre-verified by admin
          final tokens = await repo.login(
            LoginRequest(email: email, password: password),
          );
          final user = _userFromToken(tokens.accessToken, fallbackEmail: email);
          if (user == null) {
            throw const ValidationError(message: 'Mã token nhận được không hợp lệ');
          }
          await ref.read(authProvider.notifier).login(tokens, user);
        } else {
          // Require OTP verification
          setState(() {
            _isOtpMode = true;
            _otpController.clear();
          });
          _startResendTimer(60);

          if (mounted) {
            AppSnackbar.showSuccess(
              context,
              'Mã xác thực OTP đã được gửi đến email $email!',
            );
          }
        }
      } else {
        // ── Sign in flow ──
        try {
          final tokens = await repo.login(
            LoginRequest(email: email, password: password),
          );

          final user = _userFromToken(tokens.accessToken, fallbackEmail: email);
          if (user == null) {
            throw const ValidationError(message: 'Mã token nhận được không hợp lệ');
          }
          await ref.read(authProvider.notifier).login(tokens, user);
        } on AppError catch (e) {
          if (e.message.contains('Email verification required') ||
              e.message.contains('EMAIL_NOT_VERIFIED')) {
            _pendingEmail = email;
            _pendingPassword = password;
            setState(() {
              _isOtpMode = true;
              _otpController.clear();
            });
            // Try sending a fresh OTP
            try {
              await repo.resendOtp(email);
              _startResendTimer(60);
            } catch (_) {
              _startResendTimer(30);
            }
            if (mounted) {
              AppSnackbar.showInfo(
                context,
                'Tài khoản cần xác thực email. Vui lòng nhập mã OTP đã gửi!',
              );
            }
            return;
          }
          rethrow;
        }
      }
    } on AppError catch (e) {
      setState(() => _error = e);
    } catch (e) {
      setState(() => _error = UnknownError(message: e.toString()));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _submitOtp() async {
    if (!(_otpFormKey.currentState?.validate() ?? false)) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final repo = ref.read(authRepositoryProvider);
    final code = _otpController.text.trim();

    try {
      final verified = await repo.verifyEmail(_pendingEmail, code);
      if (!verified) {
        throw const ValidationError(
          message: 'Mã xác thực không hợp lệ hoặc đã hết hạn',
        );
      }

      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          'Xác thực email thành công! Đang đăng nhập...',
        );
      }

      // Auto login after verification
      if (_pendingPassword.isNotEmpty) {
        final tokens = await repo.login(
          LoginRequest(email: _pendingEmail, password: _pendingPassword),
        );
        final user =
            _userFromToken(tokens.accessToken, fallbackEmail: _pendingEmail);
        if (user == null) {
          throw const ValidationError(
            message: 'Mã token nhận được không hợp lệ',
          );
        }
        await ref.read(authProvider.notifier).login(tokens, user);
      } else {
        setState(() {
          _isOtpMode = false;
          _isRegisterMode = false;
        });
      }
    } on AppError catch (e) {
      setState(() => _error = e);
    } catch (e) {
      setState(() => _error = UnknownError(message: e.toString()));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendOtp() async {
    if (_resendCountdown > 0 || _pendingEmail.isEmpty) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final repo = ref.read(authRepositoryProvider);
    try {
      await repo.resendOtp(_pendingEmail);
      _startResendTimer(60);
      if (mounted) {
        AppSnackbar.showSuccess(
          context,
          'Mã OTP mới đã được gửi lại vào email $_pendingEmail!',
        );
      }
    } on AppError catch (e) {
      setState(() => _error = e);
    } catch (e) {
      setState(() => _error = UnknownError(message: e.toString()));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  UserDto? _userFromToken(String token, {String? fallbackEmail}) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      final jsonMap = jsonDecode(decoded) as Map<String, dynamic>;

      final id = jsonMap['sub']?.toString();
      if (id == null || id.isEmpty) return null;
      final role = jsonMap['role']?.toString() ?? _selectedRole;
      final email = jsonMap['email']?.toString() ?? fallbackEmail ?? '';

      return UserDto(
        id: id,
        email: email,
        role: role,
        isLocked: false,
        capabilities: (jsonMap['capabilities'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        createdAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      body: DotGridBackground(
        child: Stack(
          children: [
            // Ambient glowing mesh background orbs
            const Positioned(
              top: -80,
              left: -60,
              child: MeshAmbientGlow(
                radius: 170,
                opacity: 0.20,
                color1: AppColors.primaryLight,
                color2: AppColors.slackCyan,
              ),
            ),
            const Positioned(
              bottom: -100,
              right: -80,
              child: MeshAmbientGlow(
                radius: 190,
                opacity: 0.18,
                color1: AppColors.accent,
                color2: AppColors.primary,
              ),
            ),

            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // ── Slack Hero Branding ───────────────────────────
                        _buildHeroBranding(),

                        const SizedBox(height: 18),

                        // ── Luxury Feature Ticker ─────────────────────────
                        const LuxuryFeatureTicker()
                            .animate()
                            .fadeIn(delay: 200.ms, duration: 400.ms)
                            .slideY(begin: 0.1, end: 0),

                        const SizedBox(height: 18),

                        // ── Luxury Glass Form Card ─────────────────────────
                        GlassCard(
                          borderRadius: 22,
                          padding: const EdgeInsets.all(24),
                          borderColor: AppColors.border,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (!_isOtpMode) ...[
                                // ── Segmented Pill Tab Switcher ─────────────
                                _buildPillTabSwitcher(),

                                const SizedBox(height: 20),

                                // ── Subtitle ────────────────────────────────
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 220),
                                  child: Text(
                                    _isRegisterMode
                                        ? 'Tạo thông tin đăng nhập không gian làm việc dưới đây'
                                        : 'Đăng nhập để truy cập nhiệm vụ, tài liệu & hồ sơ',
                                    key: ValueKey(_isRegisterMode),
                                    style: const TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),

                                const SizedBox(height: 20),

                                // ── Credentials Form ────────────────────────
                                _buildCredentialsForm(),
                              ] else ...[
                                // ── OTP Verification View ───────────────────
                                _buildOtpVerificationView(),
                              ],
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // ── Switch mode link (only when not in OTP mode) ────
                        if (!_isOtpMode)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                _isRegisterMode
                                    ? 'Đã có tài khoản? '
                                    : "Chưa có tài khoản? ",
                                style: const TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  color: AppColors.textSecondary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              GestureDetector(
                                onTap: _toggleMode,
                                child: Text(
                                  _isRegisterMode ? 'Đăng nhập' : 'Tạo tài khoản',
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontSize: 14.5,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ],
                          ),

                        const SizedBox(height: 22),

                        // ── Workspace Footer Badge ──────────────────────────
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMedium,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.border,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PulsingStatusDot(
                                color: AppColors.onlineGreen,
                                size: 7,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Động cơ vi dịch vụ C17 • Trực tiếp & Bảo mật',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCredentialsForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            InlineErrorBanner(
              message: errorDisplayMessage(_error!),
            ).animate().fadeIn().slideY(begin: -0.1, end: 0),
            const SizedBox(height: 16),
          ],

          // Email field
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autocorrect: false,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              labelText: 'Địa chỉ Email',
              hintText: 'ten@workspace.com',
              prefixIcon: Padding(
                padding: const EdgeInsets.all(10),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.slackCyan.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.alternate_email_rounded,
                    color: AppColors.slackCyan,
                    size: 18,
                  ),
                ),
              ),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Vui lòng nhập Email';
              }
              if (!v.contains('@') || !v.contains('.')) {
                return 'Địa chỉ email không hợp lệ';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Password field
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: _isRegisterMode
                ? TextInputAction.next
                : TextInputAction.done,
            onFieldSubmitted:
                _isRegisterMode ? null : (_) => _submit(),
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              labelText: 'Mật khẩu',
              prefixIcon: Padding(
                padding: const EdgeInsets.all(10),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    color: AppColors.accent,
                    size: 18,
                  ),
                ),
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onPressed: () => setState(
                    () => _obscurePassword = !_obscurePassword),
              ),
            ),
            validator: (v) {
              if (v == null || v.isEmpty) {
                return 'Vui lòng nhập mật khẩu';
              }
              if (_isRegisterMode && v.length < 8) {
                return 'Mật khẩu phải có ít nhất 8 ký tự';
              }
              return null;
            },
          ),

          // Register extra fields
          if (_isRegisterMode) ...[
            const SizedBox(height: 16),

            // Confirm Password field
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirmPassword,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                color: AppColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
              decoration: InputDecoration(
                labelText: 'Xác nhận mật khẩu',
                prefixIcon: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.slackGreen.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.shield_outlined,
                      color: AppColors.slackGreen,
                      size: 18,
                    ),
                  ),
                ),
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: AppColors.textSecondary,
                    size: 20,
                  ),
                  onPressed: () => setState(() =>
                      _obscureConfirmPassword =
                          !_obscureConfirmPassword),
                ),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Vui lòng xác nhận mật khẩu';
                }
                if (v != _passwordController.text) {
                  return 'Mật khẩu không trùng khớp';
                }
                return null;
              },
            ).animate().fadeIn().slideY(begin: -0.08, end: 0),
          ],

          const SizedBox(height: 24),

          // Gradient Primary Action Button
          GradientPillButton(
            height: 52,
            onPressed: _submit,
            isLoading: _isLoading,
            icon: _isRegisterMode
                ? Icons.person_add_alt_1_rounded
                : Icons.login_rounded,
            text: _isRegisterMode
                ? 'Tạo tài khoản Không gian'
                : 'Đăng nhập vào Không gian',
            gradient: AppGradients.primaryButton,
          ),
        ],
      ),
    );
  }

  Widget _buildOtpVerificationView() {
    return Form(
      key: _otpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                onPressed: _backToCredentials,
                tooltip: 'Quay lại',
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'Xác thực Email (Mã OTP)',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.slackCyan.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.slackCyan.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.mark_email_unread_outlined,
                  color: AppColors.slackCyan,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Mã 6 chữ số đã gửi tới:',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _pendingEmail,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          if (_error != null) ...[
            InlineErrorBanner(
              message: errorDisplayMessage(_error!),
            ).animate().fadeIn().slideY(begin: -0.1, end: 0),
            const SizedBox(height: 16),
          ],

          // OTP input field
          TextFormField(
            controller: _otpController,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            maxLength: 6,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              letterSpacing: 8,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: '••••••',
              hintStyle: TextStyle(
                color: AppColors.textMuted.withValues(alpha: 0.4),
                letterSpacing: 8,
              ),
              labelText: 'Nhập mã OTP 6 số',
              floatingLabelAlignment: FloatingLabelAlignment.center,
              prefixIcon: const Padding(
                padding: EdgeInsets.all(10),
                child: Icon(
                  Icons.password_rounded,
                  color: AppColors.slackGreen,
                  size: 20,
                ),
              ),
            ),
            validator: (v) {
              if (v == null || v.trim().length != 6) {
                return 'Mã OTP phải gồm đúng 6 chữ số';
              }
              return null;
            },
            onFieldSubmitted: (_) => _submitOtp(),
          ),

          const SizedBox(height: 20),

          // Verify Button
          GradientPillButton(
            height: 52,
            onPressed: _submitOtp,
            isLoading: _isLoading,
            icon: Icons.verified_user_rounded,
            text: 'Xác nhận & Đăng nhập',
            gradient: AppGradients.primaryButton,
          ),

          const SizedBox(height: 16),

          // Resend OTP Row
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _resendCountdown > 0
                    ? 'Gửi lại mã sau ${_resendCountdown}s'
                    : 'Chưa nhận được mã? ',
                style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  color: AppColors.textSecondary,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_resendCountdown == 0)
                GestureDetector(
                  onTap: _isLoading ? null : _resendOtp,
                  child: const Text(
                    'Gửi lại OTP',
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                      fontSize: 13.5,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBranding() {
    return Column(
      children: [
        LuxuryOrbitalRings(
          size: 108,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: AppColors.surfaceMedium,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.2),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(12),
            child: const SlackLogoIcon(size: 48),
          ),
        )
            .animate()
            .fadeIn(duration: 500.ms)
            .scale(begin: const Offset(0.85, 0.85), end: const Offset(1, 1)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'C17',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w900,
                fontSize: 28,
                letterSpacing: -0.5,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: AppGradients.primaryButton,
                borderRadius: BorderRadius.circular(8),
                boxShadow: AppShadows.primaryGlow,
              ),
              child: const Text(
                'KHÔNG GIAN DOANH NGHIỆP',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                  letterSpacing: 0.8,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Nhiệm vụ, Tài liệu & Bản ghi thời gian thực',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildPillTabSwitcher() {
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1.2),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _isRegisterMode ? _toggleMode : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: !_isRegisterMode ? AppGradients.primaryButton : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: !_isRegisterMode ? AppShadows.primaryGlow : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.login_rounded,
                      size: 18,
                      color: !_isRegisterMode
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Đăng nhập',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: !_isRegisterMode
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: !_isRegisterMode ? _toggleMode : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                decoration: BoxDecoration(
                  gradient: _isRegisterMode ? AppGradients.primaryButton : null,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _isRegisterMode ? AppShadows.primaryGlow : null,
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.app_registration_rounded,
                      size: 18,
                      color: _isRegisterMode
                          ? Colors.white
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Đăng ký',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                        color: _isRegisterMode
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
