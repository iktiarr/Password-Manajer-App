import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import 'dashboard_screen.dart';

// ================= AUTH SCREEN (LOGIN & REGISTER) =================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  bool _isLogin = true;
  int _loginMethodTab = 0; // 0: Email & Pass, 1: Username & Pass, 2: Kode Khusus

  // Text Editing Controllers for registration
  final TextEditingController _regNameCtrl = TextEditingController();
  final TextEditingController _regUserCtrl = TextEditingController();
  final TextEditingController _regEmailCtrl = TextEditingController();
  final TextEditingController _regPassCtrl = TextEditingController();
  final TextEditingController _regCodeCtrl = TextEditingController();

  // Text Editing Controllers for login
  final TextEditingController _loginIdCtrl = TextEditingController();
  final TextEditingController _loginPassCtrl = TextEditingController();

  bool _obscurePass = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _regNameCtrl.dispose();
    _regUserCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPassCtrl.dispose();
    _regCodeCtrl.dispose();
    _loginIdCtrl.dispose();
    _loginPassCtrl.dispose();
    super.dispose();
  }

  void _showFeedback(String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              success ? Icons.check_circle_rounded : Icons.error_rounded,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ],
        ),
        backgroundColor: success ? Colors.teal : Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _handleRegister() async {
    setState(() => _isLoading = true);
    final error = await StorageService.registerUser(
      name: _regNameCtrl.text,
      username: _regUserCtrl.text,
      email: _regEmailCtrl.text,
      password: _regPassCtrl.text,
      specialCode: _regCodeCtrl.text,
    );

    setState(() => _isLoading = false);

    if (error != null) {
      _showFeedback(error, false);
    } else {
      _showFeedback("Pendaftaran Berhasil! Silakan masuk.", true);
      // Clean forms
      _regNameCtrl.clear();
      _regUserCtrl.clear();
      _regEmailCtrl.clear();
      _regPassCtrl.clear();
      _regCodeCtrl.clear();
      setState(() => _isLogin = true);
    }
  }

  Future<void> _handleLogin() async {
    setState(() => _isLoading = true);

    String methodStr = 'email';
    if (_loginMethodTab == 1) methodStr = 'username';
    if (_loginMethodTab == 2) methodStr = 'code';

    final user = await StorageService.loginUser(
      identifier: _loginIdCtrl.text,
      credential: methodStr == 'code' ? '' : _loginPassCtrl.text,
      method: methodStr,
    );

    setState(() => _isLoading = false);

    if (user != null) {
      currentUser = user;
      _showFeedback("Selamat Datang Kembali, ${user['name']}!", true);
      
      if (!mounted) return;
      // Navigate to Dashboard
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
      );
    } else {
      _showFeedback("Kredensial salah atau tidak ditemukan!", false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Theme selector at top right
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  onPressed: () {
                    themeModeNotifier.value =
                        isDark ? ThemeMode.light : ThemeMode.dark;
                  },
                  icon: Icon(
                    isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                    color: const Color(0xFF4F46E5),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              
              // Header logo
              Center(
                child: Hero(
                  tag: 'keyLogo',
                  child: ShaderMask(
                    blendMode: BlendMode.srcIn,
                    shaderCallback: (bounds) => const LinearGradient(
                      colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                    ).createShader(bounds),
                    child: const Icon(
                      Icons.vpn_key_rounded,
                      size: 48,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Segmented state selector
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isLogin = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _isLogin
                                ? (isDark ? const Color(0xFF334155) : Colors.white)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: _isLogin
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4,
                                    )
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              'Masuk',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _isLogin
                                    ? const Color(0xFF4F46E5)
                                    : (isDark ? Colors.white70 : Colors.black54),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isLogin = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: !_isLogin
                                ? (isDark ? const Color(0xFF334155) : Colors.white)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                            boxShadow: !_isLogin
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 4,
                                    )
                                  ]
                                : [],
                          ),
                          child: Center(
                            child: Text(
                              'Daftar Baru',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: !_isLogin
                                    ? const Color(0xFF4F46E5)
                                    : (isDark ? Colors.white70 : Colors.black54),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              if (_isLogin) ...[
                // LOGIN PANEL
                const Text(
                  'Selamat Datang',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Pilih salah satu metode masuk di bawah ini',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 18),

                // Method tab buttons
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildTabButton('Email & Password', 0),
                      const SizedBox(width: 8),
                      _buildTabButton('Username & Password', 1),
                      const SizedBox(width: 8),
                      _buildTabButton('Kode Khusus', 2),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Dynamic Input Form depending on chosen method
                if (_loginMethodTab == 0) ...[
                  _buildTextField(
                    controller: _loginIdCtrl,
                    hint: 'Masukkan Email Anda',
                    label: 'Alamat Email',
                    icon: Icons.mail_rounded,
                  ),
                  const SizedBox(height: 16),
                  _buildPasswordField(_loginPassCtrl, 'Password'),
                ] else if (_loginMethodTab == 1) ...[
                  _buildTextField(
                    controller: _loginIdCtrl,
                    hint: 'Masukkan Username Anda',
                    label: 'Username',
                    icon: Icons.alternate_email_rounded,
                  ),
                  const SizedBox(height: 16),
                  _buildPasswordField(_loginPassCtrl, 'Password'),
                ] else ...[
                  _buildTextField(
                    controller: _loginIdCtrl,
                    hint: 'Masukkan Kode Khusus Pendaftaran Anda',
                    label: 'Kode Khusus',
                    icon: Icons.vpn_key_rounded,
                  ),
                ],

                const SizedBox(height: 32),

                // Submit Button Login
                _buildActionButton(
                  onPressed: _handleLogin,
                  text: 'Masuk Sekarang',
                ),
              ] else ...[
                // REGISTRATION PANEL
                const Text(
                  'Buat Akun Baru',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Masukkan detail lengkap Anda secara akurat',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
                const SizedBox(height: 24),

                _buildTextField(
                  controller: _regNameCtrl,
                  hint: 'Masukkan Nama Lengkap Anda',
                  label: 'Nama Lengkap',
                  icon: Icons.person_rounded,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _regUserCtrl,
                  hint: 'Contoh: masdan_cool',
                  label: 'Username (Harus Unik)',
                  icon: Icons.alternate_email_rounded,
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _regEmailCtrl,
                  hint: 'Contoh: masdan@gmail.com',
                  label: 'Email Aktif (Harus Unik)',
                  icon: Icons.mail_rounded,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                _buildPasswordField(_regPassCtrl, 'Password Akun'),
                const SizedBox(height: 16),
                _buildTextField(
                  controller: _regCodeCtrl,
                  hint: 'Contoh: PM-8829',
                  label: 'Kode Khusus Untuk Akses Cepat (Harus Unik)',
                  icon: Icons.vpn_key_rounded,
                ),
                
                const SizedBox(height: 32),

                // Submit Button Register
                _buildActionButton(
                  onPressed: _handleRegister,
                  text: 'Daftar Sekarang',
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabButton(String title, int idx) {
    final active = _loginMethodTab == idx;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () {
        setState(() {
          _loginMethodTab = idx;
          _loginIdCtrl.clear();
          _loginPassCtrl.clear();
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: active
              ? const Color(0xFF4F46E5)
              : (isDark ? const Color(0xFF1E293B) : Colors.grey.shade100),
          border: Border.all(
            color: active
                ? const Color(0xFF4F46E5)
                : (isDark ? const Color(0xFF334155) : Colors.grey.shade300),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: active ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: const Color(0xFF4F46E5)),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFEC4899), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField(TextEditingController controller, String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: _obscurePass,
          decoration: InputDecoration(
            hintText: '••••••••',
            prefixIcon: const Icon(Icons.lock_rounded, color: Color(0xFF4F46E5)),
            suffixIcon: IconButton(
              onPressed: () => setState(() => _obscurePass = !_obscurePass),
              icon: Icon(
                _obscurePass ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                color: Colors.grey,
              ),
            ),
            filled: true,
            fillColor: isDark ? const Color(0xFF1E293B) : const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFFEC4899), width: 1.5),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({required VoidCallback onPressed, required String text}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14.0),
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
      ),
      child: ElevatedButton(
        onPressed: _isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(vertical: 18),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14.0)),
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
              )
            : Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
      ),
    );
  }
}
