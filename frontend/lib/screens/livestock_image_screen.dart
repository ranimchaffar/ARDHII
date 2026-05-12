import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/livestock_provider.dart';
import '../theme/app_theme.dart';
import 'livestock_result_screen.dart';

class LivestockImageScreen extends StatefulWidget {
  const LivestockImageScreen({super.key});

  @override
  State<LivestockImageScreen> createState() => _LivestockImageScreenState();
}

class _LivestockImageScreenState extends State<LivestockImageScreen> {
  final _picker = ImagePicker();

  Future<void> _pick(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1280,
      );
      if (picked == null) return;
      if (!mounted) return;
      context.read<LivestockProvider>().setImage(File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not access image: $e')),
      );
    }
  }

  Future<void> _diagnose() async {
    final provider = context.read<LivestockProvider>();
    if (provider.imageFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick an image first.')),
      );
      return;
    }
    await provider.diagnoseImage();
    if (!mounted) return;
    if (provider.status == LivestockStatus.success) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const LivestockResultScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.errorMessage)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LivestockProvider>();
    final image = provider.imageFile;
    final loading = provider.status == LivestockStatus.loading;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Image Diagnosis'),
        leading: const BackButton(),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildIntro(),
                    const SizedBox(height: 20),
                    _buildPreviewBox(image),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pick(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Camera'),
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: const BorderSide(
                                color: ArdhiColors.gray200,
                              ),
                              foregroundColor: ArdhiColors.gray800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pick(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery'),
                            style: OutlinedButton.styleFrom(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              side: const BorderSide(
                                color: ArdhiColors.gray200,
                              ),
                              foregroundColor: ArdhiColors.gray800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildHints(),
                  ],
                ),
              ),
            ),
            _buildSubmitBar(image, loading),
          ],
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE6F1FB),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🔬', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'EfficientNet classifies the image into one of nine disease '
              'groups (Dental, Digestive, Eye, Healthy, Parasitic, '
              'Respiratory, Skin, Urinary, Viral).',
              style: GoogleFonts.dmSans(
                fontSize: 12,
                color: const Color(0xFF185FA5),
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewBox(File? image) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: ArdhiColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: image == null
                ? ArdhiColors.gray200
                : const Color(0xFF185FA5).withOpacity(0.4),
            style: BorderStyle.solid,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: image == null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.add_photo_alternate_outlined,
                        size: 48, color: ArdhiColors.gray400),
                    const SizedBox(height: 10),
                    Text(
                      'No image selected',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        color: ArdhiColors.gray600,
                      ),
                    ),
                  ],
                ),
              )
            : Image.file(image, fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildHints() {
    final hints = [
      'Good lighting, sharp focus, the affected area filling the frame.',
      'JPEG or PNG, under 10 MB.',
      'Skin, dental, or eye conditions are the most reliable visual classes.',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: hints
          .map(
            (h) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('•   ',
                      style: TextStyle(color: ArdhiColors.gray400)),
                  Expanded(
                    child: Text(
                      h,
                      style: GoogleFonts.dmSans(
                        fontSize: 12,
                        color: ArdhiColors.gray600,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildSubmitBar(File? image, bool loading) {
    final enabled = image != null && !loading;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: enabled ? _diagnose : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF185FA5),
              foregroundColor: Colors.white,
              disabledBackgroundColor: ArdhiColors.gray200,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.6,
                    ),
                  )
                : Text(
                    'Analyze Image',
                    style: GoogleFonts.dmSans(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
