import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/app_constants.dart';
import '../l10n/app_translations.dart';
import '../providers/water_provider.dart';
import '../widgets/settings/legal_privacy_settings_card.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  String _selectedGender = 'Erkek';
  final TextEditingController _ageController = TextEditingController(text: '25');
  final TextEditingController _weightController = TextEditingController(text: '70');
  
  int? _calculatedGoal;
  bool _acceptedPrivacy = false;
  bool _acceptedDisclaimer = false;

  // Stored gender values stay Turkish; only the labels are translated
  static const Map<String, String> _genderKeys = {
    'Erkek': 'ob_male',
    'Kadın': 'ob_female',
    'Diğer': 'ob_other',
  };

  String _t(String key) => AppTranslations.get(
        key,
        lang: Provider.of<WaterProvider>(context, listen: false).language,
      );

  void _calculateAndShowGoal() {
    final age = int.tryParse(_ageController.text.trim()) ?? 25;
    final weight = double.tryParse(_weightController.text.trim().replaceAll(',', '.')) ?? 70.0;
    
    final provider = Provider.of<WaterProvider>(context, listen: false);
    final goal = provider.calculateDailyGoal(
      gender: _selectedGender,
      age: age,
      weight: weight,
    );

    setState(() {
      _calculatedGoal = goal;
    });

    // Show custom modal sheet to present computed goal
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final mediaQuery = MediaQuery.of(sheetContext);
        final systemBottomInset = mediaQuery.viewPadding.bottom > mediaQuery.padding.bottom
            ? mediaQuery.viewPadding.bottom
            : mediaQuery.padding.bottom;
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 24,
            bottom: mediaQuery.viewInsets.bottom + systemBottomInset + 32,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60,
                    height: 6,
                    decoration: BoxDecoration(
                      color: Colors.blue.shade100,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _t('ob_goal_ready'),
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '$_calculatedGoal ml',
                      style: TextStyle(
                        fontSize: 46,
                        fontWeight: FontWeight.w900,
                        color: Colors.blue.shade800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${_t('ob_gender')}: ${_t(_genderKeys[_selectedGender]!)}  •  ${_t('ob_age')}: $age  •  ${_t('ob_weight')}: $weight kg',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _t('ob_goal_note'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () async {
                      // Close the bottom sheet popup immediately first
                      if (Navigator.of(sheetContext).canPop()) {
                        Navigator.of(sheetContext).pop();
                      }
                      await provider.updateProfile(
                        gender: _selectedGender,
                        age: age,
                        weight: weight,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade600,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 2,
                    ),
                    child: Text(
                      _t('ob_start'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _ageController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<WaterProvider>(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue.shade100,
              Colors.blue.shade50,
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Language can only be changed here before Settings exists
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => provider.updateLanguage(
                      provider.language == 'en' ? 'tr' : 'en',
                    ),
                    icon: const Icon(Icons.language_rounded, size: 18),
                    label: Text(provider.language == 'en' ? 'Türkçe' : 'English'),
                  ),
                ),
                // App Logo area
                Container(
                  width: 92,
                  height: 92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF1E3A8A).withValues(alpha: 0.25),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 92,
                    height: 92,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppBrand.shout(provider.language),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: Colors.blue.shade900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _t('ob_subtitle'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.blue.shade800.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 22),
                // Registration Form Card
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.shade900.withValues(alpha: 0.05),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _t('ob_profile'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade900,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Gender selection
                      Text(
                        _t('ob_gender'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: ['Erkek', 'Kadın', 'Diğer'].map((gender) {
                          final isSelected = _selectedGender == gender;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4.0),
                              child: InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedGender = gender;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? Colors.blue.shade600
                                        : Colors.blue.shade50.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? Colors.blue.shade600
                                          : Colors.blue.shade100,
                                      width: 1,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      _t(_genderKeys[gender]!),
                                      style: TextStyle(
                                        color: isSelected ? Colors.white : Colors.blue.shade900,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      // Age Input
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _t('ob_age'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _ageController,
                                  keyboardType: TextInputType.number,
                                  decoration: InputDecoration(
                                    suffixText: _t('ob_age_unit'),
                                    filled: true,
                                    fillColor: Colors.blue.shade50.withValues(alpha: 0.3),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: Colors.blue.shade100),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: Colors.blue.shade50),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          // Weight Input
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _t('ob_weight'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                TextField(
                                  controller: _weightController,
                                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                  decoration: InputDecoration(
                                    suffixText: 'kg',
                                    filled: true,
                                    fillColor: Colors.blue.shade50.withValues(alpha: 0.3),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: Colors.blue.shade100),
                                    ),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(12),
                                      borderSide: BorderSide(color: Colors.blue.shade50),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Legal & Consent Checkboxes (strictly unchecked by default for KVKK/GDPR compliance)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50.withValues(alpha: 0.35),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.blue.shade100),
                        ),
                        child: Column(
                          children: [
                            _buildConsentRow(
                              key: const Key('onboarding_privacy_checkbox'),
                              value: _acceptedPrivacy,
                              onChanged: (v) => setState(() => _acceptedPrivacy = v ?? false),
                              linkText: provider.language == 'en'
                                  ? 'Privacy Policy & KVKK Notice'
                                  : 'Gizlilik Politikası ve KVKK Aydınlatma Metni',
                              suffixText: provider.language == 'en'
                                  ? ' — I have read and accept how my data is stored on-device.'
                                  : '\'ni okudum, verilerimin yalnızca cihazımda saklandığını anladım ve onaylıyorum.',
                              onLinkTap: () => LegalPrivacySettingsCard.showPrivacyPolicyModal(
                                context,
                                isDark: false,
                                isEn: provider.language == 'en',
                              ),
                            ),
                            const SizedBox(height: 6),
                            _buildConsentRow(
                              key: const Key('onboarding_disclaimer_checkbox'),
                              value: _acceptedDisclaimer,
                              onChanged: (v) => setState(() => _acceptedDisclaimer = v ?? false),
                              linkText: provider.language == 'en'
                                  ? 'Terms & Medical Disclaimer'
                                  : 'Kullanım Koşulları ve Tıbbi Sorumluluk Reddi',
                              suffixText: provider.language == 'en'
                                  ? ' — I acknowledge the water target is a general estimate, not medical advice.'
                                  : '\'ni okudum; su hedefinin tıbbi tavsiye değil genel tahmin olduğunu kabul ediyorum.',
                              onLinkTap: () => LegalPrivacySettingsCard.showMedicalDisclaimerModal(
                                context,
                                isDark: false,
                                isEn: provider.language == 'en',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Action Button (Enabled only when user actively checks both consents)
                      ElevatedButton(
                        onPressed: (_acceptedPrivacy && _acceptedDisclaimer)
                            ? _calculateAndShowGoal
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade600,
                          disabledBackgroundColor: Colors.blueGrey.shade200,
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white70,
                          minimumSize: const Size(double.infinity, 50),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: (_acceptedPrivacy && _acceptedDisclaimer) ? 3 : 0,
                          shadowColor: Colors.blue.shade300,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                _t('ob_calculate'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward_rounded, size: 18),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConsentRow({
    required Key key,
    required bool value,
    required ValueChanged<bool?> onChanged,
    required String linkText,
    required String suffixText,
    required VoidCallback onLinkTap,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 28,
          height: 28,
          child: Checkbox(
            key: key,
            value: value,
            onChanged: onChanged,
            activeColor: Colors.blue.shade700,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 11.5,
                  height: 1.35,
                  color: Colors.blueGrey.shade800,
                ),
                children: [
                  TextSpan(
                    text: linkText,
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.bold,
                      decoration: TextDecoration.underline,
                    ),
                    recognizer: TapGestureRecognizer()..onTap = onLinkTap,
                  ),
                  TextSpan(text: suffixText),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
