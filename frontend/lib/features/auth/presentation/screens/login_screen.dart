import 'package:flutter/material.dart';
import 'package:front_end/widgets/CustomTextField.dart';
import 'package:front_end/widgets/custom_button.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final supabase = Supabase.instance.client;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(height: 80),

              const Center(
                child: Text(
                  'أهلًا بك',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ),

              const SizedBox(height: 60),

              const Text("البريد الإلكتروني", style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'أدخل بريدك الإلكتروني',
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
              ),

              const SizedBox(height: 20),

              const Text("كلمة المرور", style: TextStyle(fontSize: 16)),
              const SizedBox(height: 8),

              CustomTextField(
                hintText: 'أدخل كلمة المرور',
                obscureText: true,
                controller: passwordController,
              ),

              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () async {
                    final email = emailController.text.trim();

                    if (email.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('أدخل البريد الإلكتروني')),
                      );
                      return;
                    }

                    try {
                      await supabase.auth.signInWithOtp(email: email);

                      if (!context.mounted) return;

                      Navigator.pushNamed(
                        context,
                        '/verify_reset',
                        arguments: email,
                      );
                    } catch (e) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text('حدث خطأ: $e')));
                    }
                  },
                  child: const Text(
                    "نسيت كلمة المرور؟",
                    style: TextStyle(color: Color(0xFF4C5494)),
                  ),
                ),
              ),

              const SizedBox(height: 40),

              CustomButton(
                text: 'تسجيل الدخول',
                onPressed: () async {
                  final email = emailController.text.trim();
                  final password = passwordController.text.trim();

                  if (email.isEmpty || password.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('الرجاء تعبئة جميع الحقول')),
                    );
                    return;
                  }

                  try {
                    final res = await supabase.auth.signInWithPassword(
                      email: email,
                      password: password,
                    );

                    final user = res.user;
                    if (user == null) throw "فشل تسجيل الدخول";

                    final userData =
                        await supabase
                            .from('users')
                            .select()
                            .eq('id', user.id)
                            .maybeSingle();

                    if (userData == null) {
                      throw "لم يتم العثور على بيانات المستخدم";
                    }

                    final role = userData['role'] ?? 'user';

                    if (!context.mounted) return;

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم تسجيل الدخول بنجاح')),
                    );

                    if (role == 'admin') {
                      Navigator.pushReplacementNamed(
                        context,
                        '/admin_dashboard',
                      );
                    } else {
                      Navigator.pushReplacementNamed(context, '/home');
                    }
                  } on AuthException catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text(e.message)));
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text("حدث خطأ: $e")));
                  }
                },
              ),

              const Spacer(),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("ليس لديك حساب؟ "),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacementNamed(context, '/signup');
                      },
                      child: const Text(
                        "إنشاء حساب",
                        style: TextStyle(
                          color: Color(0xFF4C5494),
                          fontWeight: FontWeight.bold,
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
    );
  }
}
