import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/utils/expense_csv.dart';

class SettingsScreen extends StatefulWidget {
  final void Function(String contactName, String contactPhone)?
  onTrustedContactUpdated;

  const SettingsScreen({super.key, this.onTrustedContactUpdated});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  final _formKey = GlobalKey<FormState>();

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final contactNameController = TextEditingController();
  final contactPhoneController = TextEditingController();

  bool loading = true;
  bool saving = false;
  bool exportingCsv = false;
  String? errorMessage;

  SupabaseClient get supabase => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Please enter your full name';
    }
    if (value.trim().length < 2) {
      return 'Name must be at least 2 characters';
    }
    return null;
  }

  String? _validatePhone(String? value, {bool required = true}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return required ? 'Please enter a phone number' : null;
    }
    final digitsOnly = text.replaceAll(RegExp(r'[\s\-\+]'), '');
    if (!RegExp(r'^\+?[0-9\s-]+$').hasMatch(text) ||
        !RegExp(r'^\d{10,13}$').hasMatch(digitsOnly)) {
      return 'Enter a valid 10-13 digit phone number';
    }
    return null;
  }

  String? _validateContactName(String? value) {
    final name = value?.trim() ?? '';
    final phone = contactPhoneController.text.trim();
    if (phone.isNotEmpty && name.isEmpty) {
      return 'Please provide a name for this contact';
    }
    return null;
  }

  String? _validateContactPhone(String? value) {
    final phone = value?.trim() ?? '';
    final name = contactNameController.text.trim();
    if (name.isNotEmpty && phone.isEmpty) {
      return 'Please provide a phone number for this contact';
    }
    if (phone.isNotEmpty) {
      return _validatePhone(phone, required: false);
    }
    return null;
  }

  Future<void> loadProfile() async {
    setState(() {
      loading = true;
      errorMessage = null;
    });
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first');
      }

      final data = await supabase
          .from('sellers')
          .select('name, phone, trusted_contact_name, trusted_contact_phone')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (data != null) {
        nameController.text = data['name'] as String? ?? '';
        phoneController.text = data['phone'] as String? ?? '';
        contactNameController.text =
            data['trusted_contact_name'] as String? ?? '';
        contactPhoneController.text =
            data['trusted_contact_phone'] as String? ?? '';
      }

      setState(() {
        loading = false;
        errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = 'Unable to load profile. Please check your connection.';
      });
    }
  }

  Future<void> saveProfile() async {
    if (saving) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => saving = true);

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first');
      }

      final name = nameController.text.trim();
      final phone = phoneController.text.trim();
      final contactName = contactNameController.text.trim();
      final contactPhone = contactPhoneController.text.trim();

      await supabase.from('sellers').upsert({
        'id': user.id,
        'name': name,
        'phone': phone,
        'trusted_contact_name': contactName,
        'trusted_contact_phone': contactPhone,
      });

      // Notify parent/home screen of the updated trusted contact
      widget.onTrustedContactUpdated?.call(contactName, contactPhone);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save settings: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> signOut() async {
    try {
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      await Supabase.instance.client.auth.signOut();
      if (mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
      // AuthGate automatically displays the login screen.
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign out failed: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> logout() => signOut();

  // ─── CSV Export ───────────────────────────────────────────────────────────

  Future<void> exportExpensesCsv() async {
    if (exportingCsv) return;
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to export your expenses.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => exportingCsv = true);

    try {
      final rows = <Map<String, dynamic>>[];
      var offset = 0;
      while (true) {
        final page = await supabase
            .from('expenses')
            .select('id, category, amount, note, spent_on')
            .eq('seller_id', user.id)
            .order('spent_on', ascending: false)
            .order('id')
            .range(offset, offset + 499);
        if (!mounted) return;
        if (supabase.auth.currentUser?.id != user.id) {
          throw StateError('Your session changed. Please retry the export.');
        }
        if (page.isEmpty) break;
        rows.addAll(page);
        offset += page.length;
      }

      if (!mounted) return;

      if (rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No expense records to export yet. Add some expenses first.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final csv = buildCsv(rows);

      // Write CSV to a temp file so share_plus can send it as an attachment
      final fileName =
          'hertrust_expenses_${DateTime.now().millisecondsSinceEpoch}.csv';
      final box = context.findRenderObject() as RenderBox?;

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              utf8.encode('\uFEFF$csv'),
              mimeType: 'text/csv',
              name: fileName,
            ),
          ],
          fileNameOverrides: [fileName],
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
          subject: 'HerTrust AI — Expense Export',
          text:
              'Your HerTrust AI expense records (${rows.length} entries). '
              'Open or save the attached CSV file.',
        ),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Share sheet opened for ${rows.length} expense records. '
            'Please choose how you want to save or send the file.',
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
        ),
      );
    } on PostgrestException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Database error while exporting: ${e.message}'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Export failed: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => exportingCsv = false);
    }
  }

  // ─── Widgets ──────────────────────────────────────────────────────────────

  Widget inputField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: purple),
          filled: true,
          fillColor: const Color(0xFFFAF8FC),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE8DEEF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: purple, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFD32F2F)),
          ),
        ),
      ),
    );
  }

  Widget sectionCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF0EAF5)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C45206B),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: purple),
              const SizedBox(width: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          ...children,
        ],
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    contactNameController.dispose();
    contactPhoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6FB),
      appBar: AppBar(
        toolbarHeight: 85,
        foregroundColor: Colors.white,
        backgroundColor: darkPurple,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              'Manage your account and safety',
              style: TextStyle(fontSize: 13, color: Color(0xFFE9DDF5)),
            ),
          ],
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF45206B), Color(0xFF8956C4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
          ),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 48,
                      color: Color(0xFF81758C),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFF4A4054)),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        setState(() {
                          loading = true;
                          errorMessage = null;
                        });
                        loadProfile();
                      },
                      style: FilledButton.styleFrom(backgroundColor: purple),
                      child: const Text('Try Again'),
                    ),
                  ],
                ),
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      // ── Seller Profile ──────────────────────────────────
                      sectionCard(
                        title: 'Seller Profile',
                        icon: Icons.person_outline,
                        children: [
                          inputField(
                            'Full Name',
                            nameController,
                            Icons.badge_outlined,
                            validator: _validateName,
                          ),
                          inputField(
                            'Phone Number',
                            phoneController,
                            Icons.phone_outlined,
                            keyboardType: TextInputType.phone,
                            validator: _validatePhone,
                          ),
                        ],
                      ),

                      // ── Trusted Contact ─────────────────────────────────
                      sectionCard(
                        title: 'Trusted Contact',
                        icon: Icons.shield_outlined,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text(
                              'Delivery details can be automatically shared with this contact for your safety.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF81758C),
                              ),
                            ),
                          ),
                          inputField(
                            'Contact Name',
                            contactNameController,
                            Icons.person_outline,
                            validator: _validateContactName,
                          ),
                          inputField(
                            'Contact Phone',
                            contactPhoneController,
                            Icons.call_outlined,
                            keyboardType: TextInputType.phone,
                            validator: _validateContactPhone,
                          ),
                        ],
                      ),

                      // ── Save Profile button ─────────────────────────────
                      FilledButton.icon(
                        onPressed: saving ? null : saveProfile,
                        icon: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_outlined),
                        label: Text(
                          saving ? 'Saving...' : 'Save Changes',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: purple,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),

                      const SizedBox(height: 22),

                      // ── Data Export ─────────────────────────────────────
                      sectionCard(
                        title: 'Data Export',
                        icon: Icons.download_outlined,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(bottom: 14),
                            child: Text(
                              'Export your expense records as a CSV file. '
                              'Only your own data is included — no other seller\'s records. '
                              'The file is generated from live Supabase data and shared via your device\'s share sheet.',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF81758C),
                                height: 1.5,
                              ),
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: exportingCsv ? null : exportExpensesCsv,
                            icon: exportingCsv
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(
                                    Icons.table_chart_outlined,
                                    color: purple,
                                  ),
                            label: Text(
                              exportingCsv
                                  ? 'Preparing CSV...'
                                  : 'Export Expenses as CSV',
                              style: const TextStyle(
                                color: purple,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              side: const BorderSide(color: purple),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.lock_outline,
                                size: 15,
                                color: Color(0xFF81758C),
                              ),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text(
                                  'Your expense data is protected by Supabase Row Level Security. '
                                  'Only you can export your records.',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF81758C),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // ── Privacy & About ─────────────────────────────────
                      sectionCard(
                        title: 'Privacy & About',
                        icon: Icons.info_outline,
                        children: [
                          const Text(
                            'HerTrust AI stores your business information in Supabase, '
                            'protected by seller-specific Row Level Security policies. '
                            'Your data is never shared with other sellers.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF81758C),
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Customer names, phone numbers, and delivery addresses stored '
                            'in Delivery Safety are strictly private to your account.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Color(0xFF81758C),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),

                      // ── Sign Out ─────────────────────────────────────────
                      OutlinedButton.icon(
                        onPressed: signOut,
                        icon: const Icon(Icons.logout_rounded),
                        label: const Text(
                          'Sign Out',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB84A63),
                          minimumSize: const Size.fromHeight(52),
                          side: const BorderSide(
                            color: Color(0xFFB84A63),
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
