import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/temp_otp_overlay.dart';
import '../bloc/auth_bloc.dart';

class SignupScreen extends StatefulWidget {
  final VoidCallback onLogin;
  final void Function(String phone) onRegistered;

  const SignupScreen({super.key, required this.onLogin, required this.onRegistered});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  String _normalizePhone(String raw) {
    var phone = raw.trim().replaceAll(' ', '').replaceAll('-', '');
    if (phone.startsWith('0') && phone.length >= 10) {
      phone = '+251${phone.substring(1)}';
    } else if (phone.startsWith('9') && phone.length == 9) {
      phone = '+251$phone';
    } else if (!phone.startsWith('+')) {
      phone = '+251$phone';
    }
    return phone;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
          RegisterSubmitted(
            phone: _normalizePhone(_phoneCtrl.text),
            name: _nameCtrl.text.trim(),
            password: _passCtrl.text,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is RegistrationSuccess) {
              // Show temp OTP popup if OTP is in response
              if (state.otp != null && state.otp!.isNotEmpty) {
                TempOtpOverlay.show(context, state.otp!);
              }
              widget.onRegistered(state.phone);
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message), backgroundColor: AppColors.error),
              );
            }
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.lg),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppDimensions.xxl),
                  Text('Create Account', style: AppTextStyles.h1),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    'Join RoadHero for instant roadside help',
                    style: AppTextStyles.bodyLarge.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: AppDimensions.xl + 8),
                  AppTextField(
                    controller: _nameCtrl,
                    label: 'Full name',
                    hint: 'Abebe Kebede',
                    prefix: const Icon(Icons.person_outline, size: 20),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Name is required';
                      if (v.trim().length < 2) return 'Enter your full name';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppDimensions.md),
                  AppTextField(
                    controller: _phoneCtrl,
                    label: 'Phone number',
                    hint: '9XX XXX XXXX',
                    keyboardType: TextInputType.phone,
                    prefix: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '+251',
                            style: AppTextStyles.labelMD.copyWith(
                              fontSize: 13,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    textInputAction: TextInputAction.next,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return 'Phone number is required';
                      final clean = v.trim().replaceAll(' ', '').replaceAll('-', '');
                      if (clean.length < 9) return 'Enter a valid phone number';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppDimensions.md),
                  AppTextField(
                    controller: _passCtrl,
                    label: 'Password',
                    hint: 'Create a strong password',
                    obscureText: _obscure,
                    prefix: const Icon(Icons.lock_outline, size: 20),
                    suffix: IconButton(
                      icon: Icon(
                        _obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 20,
                        color: AppColors.textHint,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                    textInputAction: TextInputAction.done,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password is required';
                      if (v.length < 8) return 'Password must be at least 8 characters';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppDimensions.lg + 8),
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, state) {
                      return AppButton(
                        label: 'Create Account',
                        isLoading: state is AuthLoading,
                        onPressed: _submit,
                      );
                    },
                  ),
                  const SizedBox(height: AppDimensions.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Already have an account? ',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                      GestureDetector(
                        onTap: widget.onLogin,
                        child: Text(
                          'Sign In',
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
