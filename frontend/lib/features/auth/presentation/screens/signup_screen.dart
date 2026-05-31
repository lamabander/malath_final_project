import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:front_end/features/auth/presentation/screens/verification_screen.dart';
import 'package:front_end/widgets/CustomTextField.dart';
import 'package:front_end/widgets/custom_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.white,
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const SizedBox(height: 50),

                  const Center(
                    child: Text(
                      'انشاء حساب جديد',
                      style: TextStyle(
                        fontSize: 24,
                        color: Color(0xFF4C5494),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 50),

                  /// الاسم
                  const Text("اسم المستخدم"),
                  const SizedBox(height: 8),
                  CustomTextField(
                    hintText: 'ادخل اسم المستخدم باللغة الإنجليزية',
                    controller: nameController,
                  ),

                  const SizedBox(height: 16),

                  /// رقم الجوال
                  const Text("رقم الجوال"),
                  const SizedBox(height: 8),
                  CustomTextField(
                    hintText: '5XXXXXXXX',
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    prefixText: '966 ',
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                  ),

                  const SizedBox(height: 16),

                  /// البريد الإلكتروني
                  const Text("البريد الالكتروني"),
                  const SizedBox(height: 8),
                  CustomTextField(
                    hintText: 'ادخل بريدك الالكتروني',
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                  ),

                  const SizedBox(height: 16),

                  /// كلمة المرور
                  const Text("كلمة المرور"),
                  const SizedBox(height: 8),
                  CustomTextField(
                    hintText: 'ادخل كلمة المرور',
                    obscureText: true,
                    controller: passwordController,
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    "كلمة المرور يجب أن تكون 8 خانات على الأقل وتحتوي على أحرف، رقم، ورمز خاص",
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                    textAlign: TextAlign.right,
                  ),

                  const SizedBox(height: 40),

                  CustomButton(
                    text: 'تسجيل',
                    onPressed: () async {
                      final supabase = Supabase.instance.client;

                      final email = emailController.text.trim();
                      final name = nameController.text.trim();
                      final phone = '966${phoneController.text.trim()}';
                      final password = passwordController.text.trim();

                      final nameRegex = RegExp(r'^[a-zA-Z\s]+$');
                      final phoneRegex = RegExp(r'^9665\d{8}$');
                      final passwordRegex = RegExp(
                        r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[!@#$%^&(),.?":{}|<>_\-+=/\\]).{8,}$',
                      );

                      if (!nameRegex.hasMatch(name)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "اسم المستخدم يجب أن يكون باللغة الإنجليزية فقط",
                            ),
                          ),
                        );
                        return;
                      }

                      if (!phoneRegex.hasMatch(phone)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("رقم الجوال غير صحيح")),
                        );
                        return;
                      }

                      if (!passwordRegex.hasMatch(password)) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("كلمة المرور ضعيفة")),
                        );
                        return;
                      }

                      if (email.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text("الرجاء إدخال البريد الإلكتروني"),
                          ),
                        );
                        return;
                      }

                      try {
                        await supabase.auth.signInWithOtp(
                          email: email,
                          data: {'full_name': name, 'phone_number': phone},
                        );

                        if (!context.mounted) return;

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              "تم إرسال رمز التحقق إلى بريدك الإلكتروني",
                            ),
                          ),
                        );

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VerificationCode(email: email),
                          ),
                        );
                      } on AuthException catch (e) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text(e.message)));
                      } catch (e) {
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text("Error: $e")));
                      }
                    },
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
