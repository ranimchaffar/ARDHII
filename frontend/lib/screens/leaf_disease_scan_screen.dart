import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../providers/leaf_disease_provider.dart';
import '../theme/app_theme.dart';
import 'leaf_disease_result_screen.dart';

class LeafDiseaseScanScreen extends StatefulWidget {
  const LeafDiseaseScanScreen({super.key});

  @override
  State<LeafDiseaseScanScreen> createState() =>
      _LeafDiseaseScanScreenState();
}

class _LeafDiseaseScanScreenState extends State<LeafDiseaseScanScreen> {
  final _picker = ImagePicker();

  Future<void> _pick(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1024,
      );
      if (picked == null || !mounted) return;
      context.read<LeafDiseaseProvider>().setImage(File(picked.path));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Cannot access image: $e')));
    }
  }

  Future<void> _analyze() async {
    final provider = context.read<LeafDiseaseProvider>();
    await provider.analyze();
    if (!mounted) return;
    if (provider.status == LeafStatus.success) {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => const LeafDiseaseResultScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LeafDiseaseProvider>();
    final image = provider.imageFile;
    final loading = provider.isLoading;

    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Analyze Leaf'),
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
                    _buildPreview(image),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pick(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined),
                            label: const Text('Camera'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              side: const BorderSide(color: ArdhiColors.gray200),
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
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              side: const BorderSide(color: ArdhiColors.gray200),
                              foregroundColor: ArdhiColors.gray800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _buildTips(),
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
        color: const Color(0xFFe8f5ee),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('🔬', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '3-stage pipeline: MobileNetV2 identifies the disease, Grad-CAM localises it, U-Net measures the infected area.',
              style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: const Color(0xFF0a4a2f),
                  height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(File? image) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          color: ArdhiColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: image == null
                ? ArdhiColors.gray200
                : const Color(0xFF1a7a4a).withOpacity(0.4),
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
                    Text('No image selected',
                        style: GoogleFonts.dmSans(
                            fontSize: 13,
                            color: ArdhiColors.gray600)),
                  ],
                ),
              )
            : Image.file(image, fit: BoxFit.cover),
      ),
    );
  }

  Widget _buildTips() {
    final tips = [
      'Take a close-up of a single leaf against a plain background.',
      'Good lighting, sharp focus — avoid blurry or dark images.',
      'Crops supported: Pepper, Potato, Tomato.',
    ];
    return Column(
      children: tips
          .map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•   ',
                        style: TextStyle(color: ArdhiColors.gray400)),
                    Expanded(
                      child: Text(t,
                          style: GoogleFonts.dmSans(
                              fontSize: 12,
                              color: ArdhiColors.gray600,
                              height: 1.4)),
                    ),
                  ],
                ),
              ))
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
              offset: const Offset(0, -2))
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: enabled ? _analyze : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1a7a4a),
              foregroundColor: Colors.white,
              disabledBackgroundColor: ArdhiColors.gray200,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: loading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        color: Colors.white, strokeWidth: 2.6))
                : Text('Analyze Leaf',
                    style: GoogleFonts.dmSans(
                        fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      ),
    );
  }
}
