import 'dart:async';
import 'package:flutter/material.dart';
import 'package:front_end/widgets/custom_button.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class VerifyResetScreen extends StatefulWidget {
  const VerifyResetScreen({super.key});

  @override
  State<VerifyResetScreen> createState() => _VerifyResetScreenState();
}

class _VerifyResetScreenState extends State<VerifyResetScreen> {
  int _secondsRemaining = 60;
  Timer? _timer;
  String otpCode = "";

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _secondsRemaining = 60;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining == 0) {
        timer.cancel();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _resendCode(String email) async {
    if (_secondsRemaining > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('يمكنك إعادة الإرسال بعد $_secondsRemaining ثانية'),
        ),
      );
      return;
    }

    try {
      await Supabase.instance.client.auth.resend(
        type: OtpType.recovery,
        email: email,
      );

      _startTimer();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم إعادة إرسال الرمز بنجاح')),
      );
    } on AuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('فشل إعادة إرسال الرمز: $e')));
    }
  }

  Future<void> _verifyCode(String email) async {
    if (otpCode.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الرجاء إدخال الرمز بالكامل')),
      );
      return;
    }

    try {
      await Supabase.instance.client.auth.verifyOTP(
        email: email,
        token: otpCode.trim(),
        type: OtpType.recovery,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('تم التحقق بنجاح')));

      Navigator.pushReplacementNamed(context, '/reset_password');
    } on AuthException catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('فشل التحقق: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ModalRoute.of(context)!.settings.arguments as String;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text('التحقق من الهوية'),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 80),
              const Text(
                'ادخل رمز التحقق',
                style: TextStyle(
                  color: Color(0xFF818898),
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'تم إرسال رمز التحقق إلى: $email',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF818898), fontSize: 14),
              ),
              const SizedBox(height: 60),
              Directionality(
                textDirection: TextDirection.ltr,
                child: PinCodeTextField(
                  appContext: context,
                  length: 6,
                  onChanged: (value) => otpCode = value,
                  keyboardType: TextInputType.number,
                  textStyle: const TextStyle(color: Colors.black),
                  enableActiveFill: true,
                  pinTheme: PinTheme(
                    shape: PinCodeFieldShape.box,
                    borderRadius: BorderRadius.circular(10),
                    fieldHeight: 48,
                    fieldWidth: 48,
                    activeColor: Colors.blue,
                    selectedColor: Colors.blue,
                    inactiveColor: Colors.grey.shade400,
                    activeFillColor: Colors.blue.withOpacity(0.1),
                    selectedFillColor: Colors.blue.withOpacity(0.1),
                    inactiveFillColor: Colors.grey.shade200,
                  ),
                ),
              ),
              const SizedBox(height: 36),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'يمكنك إعادة إرسال الرمز بعد ',
                      style: TextStyle(color: Color(0xFF818898), fontSize: 16),
                    ),
                    TextSpan(
                      text: '$_secondsRemaining',
                      style: const TextStyle(
                        color: Color(0xFF731314),
                        fontSize: 16,
                      ),
                    ),
                    const TextSpan(
                      text: ' ثانية',
                      style: TextStyle(color: Color(0xFF818898), fontSize: 16),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _resendCode(email),
                child: const Text(
                  'إعادة إرسال الرمز',
                  style: TextStyle(color: Color(0xFF731314), fontSize: 16),
                ),
              ),
              const SizedBox(height: 32),
              CustomButton(
                text: "تأكيد الرمز",
                onPressed: () => _verifyCode(email),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
