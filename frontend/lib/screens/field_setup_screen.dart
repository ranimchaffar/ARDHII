import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../providers/crop_provider.dart';
import 'zone_input_screen.dart';

class FieldSetupScreen extends StatefulWidget {
  const FieldSetupScreen({super.key});

  @override
  State<FieldSetupScreen> createState() => _FieldSetupScreenState();
}

class _FieldSetupScreenState extends State<FieldSetupScreen> {
  final _nameController = TextEditingController(text: 'My Field');
  int _selectedZones = 2;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ArdhiColors.surface,
      appBar: AppBar(
        title: const Text('Field Setup'),
        leading: const BackButton(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 32),
            _buildFieldNameInput(),
            const SizedBox(height: 28),
            _buildZoneSelector(),
            const SizedBox(height: 28),
            _buildZonePreview(),
            const SizedBox(height: 40),
            _buildContinueButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: ArdhiColors.primary50,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            'STEP 1 OF 3',
            style: GoogleFonts.dmSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 1,
              color: ArdhiColors.primary700,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Set up your field',
          style: GoogleFonts.dmSerifDisplay(
            fontSize: 26,
            color: ArdhiColors.gray900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Name your field and choose how many zones to analyse.',
          style: GoogleFonts.dmSans(
            fontSize: 14,
            color: ArdhiColors.gray400,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildFieldNameInput() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'FIELD NAME',
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: ArdhiColors.gray400,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _nameController,
          decoration: InputDecoration(
            hintText: 'e.g. North Field, Sector A...',
            prefixIcon: const Icon(
              Icons.terrain_outlined,
              color: ArdhiColors.primary500,
              size: 20,
            ),
          ),
          style: GoogleFonts.dmSans(
            fontSize: 15,
            color: ArdhiColors.gray900,
          ),
        ),
      ],
    );
  }

  Widget _buildZoneSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'NUMBER OF ZONES',
          style: GoogleFonts.dmSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1,
            color: ArdhiColors.gray400,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'K-Means will split your field into this many zones.',
          style: GoogleFonts.dmSans(
            fontSize: 13,
            color: ArdhiColors.gray400,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: List.generate(5, (i) {
            final count = i + 1;
            final selected = count == _selectedZones;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedZones = count),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: EdgeInsets.only(right: i < 4 ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: selected
                        ? ArdhiColors.primary600
                        : ArdhiColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? ArdhiColors.primary600
                          : ArdhiColors.gray200,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: ArdhiColors.primary600.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ]
                        : [],
                  ),
                  child: Center(
                    child: Text(
                      '$count',
                      style: GoogleFonts.dmSerifDisplay(
                        fontSize: 20,
                        color: selected
                            ? ArdhiColors.white
                            : ArdhiColors.gray600,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildZonePreview() {
    final colors = [
      ArdhiColors.primary600,
      ArdhiColors.teal400,
      ArdhiColors.amber400,
      const Color(0xFF185FA5),
      const Color(0xFFAA4499),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ArdhiColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ArdhiColors.gray100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Zone Preview',
            style: GoogleFonts.dmSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: ArdhiColors.gray600,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: List.generate(_selectedZones, (i) {
              return Expanded(
                child: Container(
                  margin: EdgeInsets.only(right: i < _selectedZones - 1 ? 6 : 0),
                  height: 60,
                  decoration: BoxDecoration(
                    color: colors[i % colors.length].withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: colors[i % colors.length].withOpacity(0.4),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'Z${i + 1}',
                      style: GoogleFonts.dmSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colors[i % colors.length],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () {
          final provider = context.read<CropProvider>();
          provider.setFieldName(_nameController.text.trim().isEmpty
              ? 'My Field'
              : _nameController.text.trim());
          provider.initZones(_selectedZones);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ZoneInputScreen()),
          );
        },
        child: const Text('Continue to Zone Inputs'),
      ),
    );
  }
}
