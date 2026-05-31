import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:front_end/widgets/CustomTextField.dart';
import 'package:front_end/widgets/custom_button.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();

  bool isLoading = false;

  @override
  void dispose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _updatePassword() async {
    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (password.isEmpty || confirmPassword.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("يرجى تعبئة جميع الحقول")));
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("كلمة المرور غير متطابقة")));
      return;
    }

    try {
      setState(() => isLoading = true);

      await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: password),
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("تم تحديث كلمة المرور بنجاح")),
      );

      Navigator.pushReplacementNamed(context, '/login');
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("حدث خطأ: $e")));
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: const Text("إعادة تعيين كلمة المرور"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const SizedBox(height: 40),

              const Text("كلمة المرور الجديدة", style: TextStyle(fontSize: 16)),

              const SizedBox(height: 8),

              CustomTextField(
                controller: passwordController,
                hintText: "أدخل كلمة المرور الجديدة",
                obscureText: true,
                textInputAction: TextInputAction.next,
              ),

              const SizedBox(height: 20),

              const Text("تأكيد كلمة المرور", style: TextStyle(fontSize: 16)),

              const SizedBox(height: 8),

              CustomTextField(
                controller: confirmPasswordController,
                hintText: "أعد إدخال كلمة المرور",
                obscureText: true,
                textInputAction: TextInputAction.done,
              ),

              const SizedBox(height: 40),

              isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : CustomButton(
                    text: "تحديث كلمة المرور",
                    onPressed: _updatePassword,
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
