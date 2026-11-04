
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final contactNameController = TextEditingController();
  final contactPhoneController = TextEditingController();

  bool loading = true;
  bool saving = false;
  String? errorMessage;

  SupabaseClient get supabase => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first');
      }

      final data = await supabase
          .from('sellers')
          .select(
            'name, phone, trusted_contact_name, trusted_contact_phone',
          )
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        throw Exception('Seller profile not found');
      }

      if (!mounted) return;

      nameController.text = data['name'] ?? '';
      phoneController.text = data['phone'] ?? '';
      contactNameController.text =
          data['trusted_contact_name'] ?? '';
      contactPhoneController.text =
          data['trusted_contact_phone'] ?? '';

      setState(() {
        loading = false;
        errorMessage = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        loading = false;
        errorMessage = error.toString();
      });
    }
  }

  Future<void> saveProfile() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name')),
      );
      return;
    }

    setState(() => saving = true);

    try {
      final user = supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please log in first');
      }

      await supabase.from('sellers').update({
        'name': nameController.text.trim(),
        'phone': phoneController.text.trim(),
        'trusted_contact_name':
            contactNameController.text.trim(),
        'trusted_contact_phone':
            contactPhoneController.text.trim(),
      }).eq('id', user.id).select('id').single();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Settings saved successfully'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save: $error')),
      );
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> logout() async {
    try {
      await supabase.auth.signOut();
      // AuthGate automatically displays the login screen.
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Logout failed: $error')),
      );
    }
  }

  Widget inputField(
    String label,
    TextEditingController controller,
    IconData icon, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: purple),
          filled: true,
          fillColor: const Color(0xFFFAF8FC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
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
        border: Border.all(
          color: const Color(0xFFF0EAF5),
        ),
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
          const SizedBox(height: 20),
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
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Manage your account and safety',
              style: TextStyle(
                fontSize: 13,
                color: Color(0xFFE9DDF5),
              ),
            ),
          ],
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
                        Text(
                          errorMessage!,
                          textAlign: TextAlign.center,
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
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: 680,
                    ),
                    child: ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        sectionCard(
                          title: 'Seller Profile',
                          icon: Icons.person_outline,
                          children: [
                            inputField(
                              'Full Name',
                              nameController,
                              Icons.badge_outlined,
                            ),
                            inputField(
                              'Phone Number',
                              phoneController,
                              Icons.phone_outlined,
                              keyboardType: TextInputType.phone,
                            ),
                          ],
                        ),
                        sectionCard(
                          title: 'Trusted Contact',
                          icon: Icons.shield_outlined,
                          children: [
                            inputField(
                              'Contact Name',
                              contactNameController,
                              Icons.person_outline,
                            ),
                            inputField(
                              'Contact Phone',
                              contactPhoneController,
                              Icons.call_outlined,
                              keyboardType: TextInputType.phone,
                            ),
                          ],
                        ),
                        FilledButton.icon(
                          onPressed: saving ? null : saveProfile,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            saving
                                ? 'Saving...'
                                : 'Save Changes',
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: purple,
                            minimumSize: const Size.fromHeight(54),
                          ),
                        ),
                        const SizedBox(height: 22),
                        const ListTile(
                          leading: Icon(Icons.info_outline),
                          title: Text('About HerTrust AI'),
                          subtitle: Text(
                            'Your business information is stored '
                            'in Supabase and protected by '
                            'seller-specific access policies.',
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: logout,
                          icon: const Icon(Icons.logout),
                          label: const Text('Log Out'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB84A63),
                            minimumSize: const Size.fromHeight(52),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }
}
