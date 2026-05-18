import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../services/storage_service.dart';
import '../widgets/gradient_text.dart';
import 'welcome_screen.dart';

// ================= DASHBOARD SCREEN =================
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> _allCredentials = [];
  List<Map<String, dynamic>> _filteredCredentials = [];
  final TextEditingController _searchCtrl = TextEditingController();
  final Set<String> _revealedIds = {}; // Stores IDs of revealed passwords
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadPasswords();
    _searchCtrl.addListener(_filterPasswords);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPasswords() async {
    if (currentUser == null) return;
    setState(() => _isLoading = true);
    final list = await StorageService.getPasswords(currentUser!['username']);
    setState(() {
      _allCredentials = list;
      _filteredCredentials = list;
      _isLoading = false;
    });
  }

  void _filterPasswords() {
    final query = _searchCtrl.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredCredentials = _allCredentials;
      } else {
        _filteredCredentials = _allCredentials.where((p) {
          final service = p['serviceName']?.toString().toLowerCase() ?? '';
          final account = p['accountUsername']?.toString().toLowerCase() ?? '';
          return service.contains(query) || account.contains(query);
        }).toList();
      }
    });
  }

  void _toggleReveal(String id) {
    setState(() {
      if (_revealedIds.contains(id)) {
        _revealedIds.remove(id);
      } else {
        _revealedIds.add(id);
      }
    });
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white),
            SizedBox(width: 12),
            Text(
              "Password berhasil disalin!",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: Colors.indigo,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // Edit profile dialog
  void _openEditProfileDialog() {
    final nameCtrl = TextEditingController(text: currentUser!['name']);
    final userCtrl = TextEditingController(text: currentUser!['username']);
    final codeCtrl = TextEditingController(text: currentUser!['specialCode']);
    bool inProgress = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return AlertDialog(
              title: const Text('Edit Profil Anda', style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Lengkap',
                        prefixIcon: Icon(Icons.person, color: Color(0xFF4F46E5)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: userCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.alternate_email, color: Color(0xFF4F46E5)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: codeCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kode Khusus',
                        prefixIcon: Icon(Icons.vpn_key, color: Color(0xFF4F46E5)),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Batal'),
                ),
                ElevatedButton(
                  onPressed: inProgress
                      ? null
                      : () async {
                          setModalState(() => inProgress = true);
                          final messenger = ScaffoldMessenger.of(context);
                          final navigator = Navigator.of(context);
                          
                          final error = await StorageService.updateProfile(
                            oldUsername: currentUser!['username'],
                            newName: nameCtrl.text,
                            newUsername: userCtrl.text,
                            newSpecialCode: codeCtrl.text,
                          );
                          if (!mounted) return;
                          setModalState(() => inProgress = false);

                          if (error != null) {
                            messenger.showSnackBar(
                              SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
                            );
                          } else {
                            // Update dynamic session state
                            setState(() {
                              currentUser!['name'] = nameCtrl.text.trim();
                              currentUser!['username'] = userCtrl.text.trim().toLowerCase();
                              currentUser!['specialCode'] = codeCtrl.text.trim();
                            });
                            navigator.pop();
                            _loadPasswords();
                            messenger.showSnackBar(
                              const SnackBar(content: Text("Profil Berhasil Diperbarui!"), backgroundColor: Colors.teal),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                  ),
                  child: inProgress
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Simpan'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Open add / edit credential sheet
  void _openCredentialSheet({Map<String, dynamic>? item}) {
    final titleCtrl = TextEditingController(text: item?['serviceName'] ?? '');
    final userCtrl = TextEditingController(text: item?['accountUsername'] ?? '');
    final passCtrl = TextEditingController(text: item?['accountPassword'] ?? '');
    final isEdit = item != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E293B) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            top: 24,
            left: 24,
            right: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isEdit ? 'Ubah Kata Sandi' : 'Tambah Kata Sandi Baru',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Nama Layanan / Situs',
                  hintText: 'Contoh: Google, Netflix, Bank Mandiri',
                  prefixIcon: const Icon(Icons.desktop_windows_rounded, color: Color(0xFF4F46E5)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: userCtrl,
                decoration: InputDecoration(
                  labelText: 'Username / Email Layanan',
                  hintText: 'Masukkan nama pengguna akun layanan',
                  prefixIcon: const Icon(Icons.person_outline_rounded, color: Color(0xFF4F46E5)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passCtrl,
                decoration: InputDecoration(
                  labelText: 'Kata Sandi (Password)',
                  hintText: 'Masukkan kata sandi akun',
                  prefixIcon: const Icon(Icons.lock_outline_rounded, color: Color(0xFF4F46E5)),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12.0),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                  ),
                ),
                child: ElevatedButton(
                  onPressed: () async {
                    if (titleCtrl.text.isEmpty || userCtrl.text.isEmpty || passCtrl.text.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Semua kolom isian wajib diisi!"), backgroundColor: Colors.redAccent),
                      );
                      return;
                    }

                    final messenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);

                    if (isEdit) {
                      await StorageService.updatePassword(
                        id: item['id'],
                        serviceName: titleCtrl.text,
                        accountUsername: userCtrl.text,
                        accountPassword: passCtrl.text,
                      );
                    } else {
                      await StorageService.addPassword(
                        userRef: currentUser!['username'],
                        serviceName: titleCtrl.text,
                        accountUsername: userCtrl.text,
                        accountPassword: passCtrl.text,
                      );
                    }

                    if (!mounted) return;
                    navigator.pop();
                    _loadPasswords();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(isEdit ? "Kredensial berhasil diperbarui!" : "Kredensial baru ditambahkan!"),
                        backgroundColor: Colors.teal,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                  ),
                  child: Text(
                    isEdit ? 'Simpan Perubahan' : 'Simpan Kredensial',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Handle deletion
  void _confirmDelete(Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Kredensial?'),
          content: Text('Apakah Anda yakin ingin menghapus kata sandi untuk ${item['serviceName']}? Tindakan ini tidak dapat dibatalkan.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);

                await StorageService.deletePassword(item['id']);
                if (!mounted) return;
                navigator.pop();
                _loadPasswords();
                messenger.showSnackBar(
                  const SnackBar(content: Text("Kredensial berhasil dihapus!"), backgroundColor: Colors.redAccent),
                );
              },
              child: const Text('Hapus', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat Datang,',
                        style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          GradientText(
                            currentUser?['name'] ?? 'Pengguna',
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                            ),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('👋', style: TextStyle(fontSize: 20)),
                        ],
                      ),
                    ],
                  ),
                  
                  // Firebase connectivity and avatar profile buttons
                  Row(
                    children: [
                      // Dark / Light Theme button
                      IconButton(
                        onPressed: () {
                          themeModeNotifier.value =
                              isDark ? ThemeMode.light : ThemeMode.dark;
                        },
                        icon: Icon(
                          isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                          color: const Color(0xFF4F46E5),
                        ),
                      ),
                      const SizedBox(width: 4),
                      // Firebase Status Indicator
                      Tooltip(
                        message: StorageService.isFirebaseConnected
                            ? 'Firebase Terhubung (Cloud Sync)'
                            : 'Penyimpanan Lokal (Offline Fallback)',
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: StorageService.isFirebaseConnected ? Colors.teal : Colors.orange,
                              width: 1.5,
                            ),
                          ),
                          child: Icon(
                            StorageService.isFirebaseConnected ? Icons.cloud_done_rounded : Icons.cloud_off_rounded,
                            size: 18,
                            color: StorageService.isFirebaseConnected ? Colors.teal : Colors.orange,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Edit Profile Button
                      GestureDetector(
                        onTap: _openEditProfileDialog,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Color(0xFF4F46E5), Color(0xFFEC4899)],
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.edit_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Search Bar
              Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: 'Cari layanan atau nama akun...',
                    prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF4F46E5)),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            onPressed: () => _searchCtrl.clear(),
                            icon: const Icon(Icons.clear_rounded, color: Colors.grey),
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              const Text(
                'Daftar Sandi Tersimpan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),

              // List of Passwords
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredCredentials.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.lock_reset_rounded,
                                  size: 72,
                                  color: Colors.grey.withValues(alpha: 0.5),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Belum ada kata sandi',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Klik tombol + di kanan bawah untuk menambah',
                                  style: TextStyle(color: Colors.grey, fontSize: 13),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            itemCount: _filteredCredentials.length,
                            itemBuilder: (context, index) {
                              final item = _filteredCredentials[index];
                              final id = item['id'].toString();
                              final isRevealed = _revealedIds.contains(id);
                              final service = item['serviceName'] ?? 'Situs';
                              final account = item['accountUsername'] ?? '';
                              final pass = item['accountPassword'] ?? '';
                              
                              // Select color theme based on index for colorful vibrant feel
                              final List<Color> colors = [
                                const Color(0xFF4F46E5), // Indigo
                                const Color(0xFFEC4899), // Pink
                                const Color(0xFF14B8A6), // Teal
                                const Color(0xFFF59E0B), // Amber
                              ];
                              final cardColor = colors[index % colors.length];

                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: cardColor.withValues(alpha: 0.15),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.015),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  leading: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: cardColor.withValues(alpha: 0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.lock_outline_rounded,
                                      color: cardColor,
                                      size: 22,
                                    ),
                                  ),
                                  title: Text(
                                    service,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 4),
                                      Text(
                                        account,
                                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                                      ),
                                      const SizedBox(height: 6),
                                      // Masked or visible password
                                      Text(
                                        isRevealed ? pass : '••••••••••••',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: isRevealed ? FontWeight.bold : FontWeight.w900,
                                          color: isRevealed ? cardColor : Colors.grey,
                                          letterSpacing: isRevealed ? 0.5 : 2.0,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      // Eye Button
                                      IconButton(
                                        onPressed: () => _toggleReveal(id),
                                        icon: Icon(
                                          isRevealed ? Icons.visibility_rounded : Icons.visibility_off_rounded,
                                          size: 20,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      // Copy Button
                                      IconButton(
                                        onPressed: () => _copyToClipboard(pass),
                                        icon: const Icon(
                                          Icons.copy_rounded,
                                          size: 20,
                                          color: Colors.grey,
                                        ),
                                      ),
                                      // Popup menu titik 3
                                      PopupMenuButton<String>(
                                        onSelected: (val) {
                                          if (val == 'edit') {
                                            _openCredentialSheet(item: item);
                                          } else if (val == 'hapus') {
                                            _confirmDelete(item);
                                          }
                                        },
                                        itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Row(
                                              children: [
                                                Icon(Icons.edit_rounded, size: 18, color: Colors.grey),
                                                SizedBox(width: 8),
                                                Text('Ubah'),
                                              ],
                                            ),
                                          ),
                                          const PopupMenuItem<String>(
                                            value: 'hapus',
                                            child: Row(
                                              children: [
                                                Icon(Icons.delete_rounded, size: 18, color: Colors.redAccent),
                                                SizedBox(width: 8),
                                                Text('Hapus', style: TextStyle(color: Colors.redAccent)),
                                              ],
                                            ),
                                          ),
                                        ],
                                        icon: const Icon(Icons.more_vert_rounded, color: Colors.grey),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),

              // Logout Button
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    currentUser = null;
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(builder: (context) => const WelcomeScreen()),
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18, color: Colors.redAccent),
                  label: const Text(
                    'Keluar Akun',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openCredentialSheet(),
        backgroundColor: const Color(0xFF4F46E5),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
      ),
    );
  }
}
