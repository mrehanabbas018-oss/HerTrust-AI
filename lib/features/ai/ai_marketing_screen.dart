import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AiMarketingScreen extends StatefulWidget {
  const AiMarketingScreen({super.key});

  @override
  State<AiMarketingScreen> createState() => _AiMarketingScreenState();
}

class _AiMarketingScreenState extends State<AiMarketingScreen> {
  static const purple = Color(0xFF5B2A86);
  static const darkPurple = Color(0xFF45206B);

  // Change to true only after the backend is
  // deployed, secured, and successfully tested.
  static const bool aiBackendReady = true;

  final productController = TextEditingController();
  final detailsController = TextEditingController();

  String selectedMode = 'description';
  String generatedText = '';
  bool loading = false;

  Future<void> generateContent() async {
    final productName = productController.text.trim();
    final details = detailsController.text.trim();

    if (productName.isEmpty || details.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter product details')),
      );
      return;
    }

    if (!aiBackendReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI backend setup is not finished yet.')),
      );
      return;
    }

    setState(() {
      loading = true;
      generatedText = '';
    });

    try {
      final supabase = Supabase.instance.client;

      if (supabase.auth.currentUser == null) {
        throw Exception('Please log in first');
      }

      final response = await supabase.functions.invoke(
        'ai-marketing',
        body: {
          'productName': productName,
          'details': details,
          'mode': selectedMode,
        },
      );

      final data = response.data;

      if (response.status < 200 ||
          response.status >= 300 ||
          data is! Map ||
          data['generatedText'] is! String) {
        throw Exception('Invalid AI response');
      }

      if (!mounted) return;

      setState(() {
        generatedText = data['generatedText'] as String;
      });
    } on FunctionException catch (error) {
      if (!mounted) return;

      String message;

      if (error.status == 429) {
        message = 'You have reached your daily limit of 10 AI requests.';
      } else if (error.status == 401 || error.status == 403) {
        message = 'Please log in again to use AI.';
      } else if (error.status == 502 || error.status == 503) {
        message = 'AI service is temporarily unavailable. Try later.';
      } else {
        message = 'Unable to generate content. Please try again.';
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Connection error. Please check your internet.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    productController.dispose();
    detailsController.dispose();
    super.dispose();
  }

  InputDecoration inputStyle(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: purple),
      filled: true,
      fillColor: const Color(0xFFFAF8FC),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE8DEEF)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFE8DEEF)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: purple, width: 2),
      ),
    );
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
              'AI Marketing Assistant',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
            Text(
              'Create smarter product marketing',
              style: TextStyle(color: Color(0xFFE9DDF5), fontSize: 12),
            ),
          ],
        ),
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              // AI introduction card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF45206B), Color(0xFF8956C4)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.auto_awesome, size: 38, color: Colors.white),
                    SizedBox(height: 15),
                    Text(
                      'Grow your business with AI',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 9),
                    Text(
                      'Turn your product information into '
                      'professional descriptions and '
                      'promotional messages.',
                      style: TextStyle(color: Color(0xFFE9DDF5), height: 1.5),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Product information
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF0EAF5)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Product Information',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 22),

                    const Text(
                      'Product Name',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: productController,
                      maxLength: 120,
                      decoration: inputStyle(
                        'e.g. Handmade Leather Bag',
                        Icons.shopping_bag_outlined,
                      ),
                    ),

                    const SizedBox(height: 15),

                    const Text(
                      'Product Details',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: darkPurple,
                      ),
                    ),

                    const SizedBox(height: 10),

                    TextField(
                      controller: detailsController,
                      maxLines: 4,
                      maxLength: 800,
                      decoration: inputStyle(
                        'Describe material, colors, '
                        'quality and special features...',
                        Icons.description_outlined,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              const Text(
                'What would you like to create?',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: darkPurple,
                ),
              ),

              const SizedBox(height: 14),

              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ChoiceChip(
                    avatar: Icon(
                      Icons.description_outlined,
                      size: 18,
                      color: selectedMode == 'description'
                          ? Colors.white
                          : purple,
                    ),
                    label: const Text('Product Description'),
                    selected: selectedMode == 'description',
                    showCheckmark: false,
                    selectedColor: purple,
                    labelStyle: TextStyle(
                      color: selectedMode == 'description'
                          ? Colors.white
                          : darkPurple,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedMode = 'description';
                      });
                    },
                  ),

                  ChoiceChip(
                    avatar: Icon(
                      Icons.campaign_outlined,
                      size: 18,
                      color: selectedMode == 'whatsapp' ? Colors.white : purple,
                    ),
                    label: const Text('WhatsApp Promotion'),
                    selected: selectedMode == 'whatsapp',
                    showCheckmark: false,
                    selectedColor: purple,
                    labelStyle: TextStyle(
                      color: selectedMode == 'whatsapp'
                          ? Colors.white
                          : darkPurple,
                    ),
                    onSelected: (_) {
                      setState(() {
                        selectedMode = 'whatsapp';
                      });
                    },
                  ),
                ],
              ),

              const SizedBox(height: 25),

              FilledButton.icon(
                onPressed: loading ? null : generateContent,
                icon: loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  loading ? 'Generating...' : 'Generate with AI',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: purple,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),

              if (!aiBackendReady)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    'AI generation will become available '
                    'after backend setup is complete.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF81758C), fontSize: 12),
                  ),
                ),

              // AI-generated result
              if (generatedText.isNotEmpty) ...[
                const SizedBox(height: 28),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFDDD0E9)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.auto_awesome, color: purple),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'AI Generated Content',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: darkPurple,
                              ),
                            ),
                          ),

                          IconButton(
                            tooltip: 'Copy content',
                            onPressed: () async {
                              await Clipboard.setData(
                                ClipboardData(text: generatedText),
                              );

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Content copied')),
                              );
                            },
                            icon: const Icon(
                              Icons.copy_outlined,
                              color: purple,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 15),

                      SelectableText(
                        generatedText,
                        style: const TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: Color(0xFF45206B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }
}
