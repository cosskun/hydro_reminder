import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../providers/water_provider.dart';
import 'settings_card_wrapper.dart';

class LegalPrivacySettingsCard extends StatelessWidget {
  const LegalPrivacySettingsCard({super.key});

  static const MethodChannel _platformChannel =
      MethodChannel('com.cosskun.icsene/alarm_haptics');
  static const String privacyPolicyUrlTr =
      'https://cosskun.github.io/hydro_reminder/privacy.html';
  static const String privacyPolicyUrlEn =
      'https://cosskun.github.io/hydro_reminder/privacy.html#en';

  static Future<void> openPrivacyPolicyWeb(bool isEn) async {
    try {
      await _platformChannel.invokeMethod('openExternalUrl', {
        'url': isEn ? privacyPolicyUrlEn : privacyPolicyUrlTr,
      });
    } catch (_) {}
  }

  static void showPrivacyPolicyModal(
    BuildContext context, {
    required bool isDark,
    required bool isEn,
  }) {
    _showLegalModal(
      context,
      isDark: isDark,
      emoji: '🔒',
      title: isEn ? 'Privacy Policy & KVKK' : 'Gizlilik Politikası & KVKK',
      buttonText: isEn ? 'I Have Read and Understood' : 'Okudum, Anladım',
      webLinkLabel: isEn ? 'Open Privacy Policy Website' : 'Gizlilik Politikasını Web\'de Aç',
      onWebLinkTap: () => openPrivacyPolicyWeb(isEn),
      sections: isEn
          ? const [
              {
                'heading': '1. 100% On-Device Data Storage (Serverless Architecture)',
                'body':
                    'Your age, weight, gender, daily water goals, and beverage logs entered in Go Sip are stored strictly on your phone’s secure local storage. None of your personal data is sent to remote servers, sold, or shared with third parties.',
              },
              {
                'heading': '2. Notification & Alarm Permissions',
                'body':
                    'Notification permissions are only used to send water reminders at your designated hours, show the live progress bar, and display end-of-day summaries. If denied or disabled, in-app notification toggles turn off automatically and no notifications are sent.',
              },
              {
                'heading': '3. Apple Health (HealthKit) & Google Health Connect',
                'body':
                    'Health synchronization is disabled by default. Only when you explicitly grant permission in Settings will logged water intake (Dietary Water / Hydration) be written to your health app. This data is never used for advertising or data mining.',
              },
              {
                'heading': '4. Right to Erasure & Data Deletion',
                'body':
                    'You can permanently and irreversibly erase all your historical logs by tapping "Reset All Data" under Settings > Danger Zone, or simply by uninstalling the application from your device.',
              },
            ]
          : const [
              {
                'heading': '1. %100 Cihaz İçi Veri Saklama (Sunucusuz Mimari)',
                'body':
                    'İçsene uygulamasında girdiğiniz yaş, kilo, cinsiyet, günlük su hedefleri ve içecek kayıtları yalnızca kendi telefonunuzun güvenli yerel hafızasında saklanır. Hiçbir kişisel veriniz uzak sunuculara gönderilmez, satılmaz veya üçüncü taraflarla paylaşılmaz.',
              },
              {
                'heading': '2. Bildirim ve Alarm İzinleri',
                'body':
                    'Bildirim izni yalnızca belirlediğiniz saatlerde su içme hatırlatıcısı, canlı ilerleme çubuğu ve gün sonu özeti göstermek için kullanılır. Bildirim iznini reddetmeniz veya kapatmanız halinde uygulama içi bildirim anahtarları otomatik olarak kapanır ve hiçbir bildirim gönderilmez.',
              },
              {
                'heading': '3. Apple Sağlık (HealthKit) & Google Health Connect',
                'body':
                    'Sağlık senkronizasyonu varsayılan olarak kapalıdır. Yalnızca siz Ayarlar ekranından açıkça izin verdiğinizde içtiğiniz su miktarı (Dietary Water / Hydration) sağlık uygulamasına yazılır. Bu veriler reklam veya veri madenciliği amacıyla asla kullanılmaz.',
              },
              {
                'heading': '4. KVKK Kapsamında Unutulma ve Veri Silme Hakkı',
                'body':
                    'Ayarlar > Tehlikeli Bölge altındaki "Tüm Verileri Sıfırla" butonunu kullanarak veya uygulamayı cihazınızdan kaldırarak tüm geçmiş kayıtlarınızı kalıcı ve geri döndürülemez biçimde silebilirsiniz.',
              },
            ],
    );
  }

  static void showMedicalDisclaimerModal(
    BuildContext context, {
    required bool isDark,
    required bool isEn,
  }) {
    _showLegalModal(
      context,
      isDark: isDark,
      emoji: '⚕️',
      title: isEn ? 'Terms & Medical Disclaimer' : 'Kullanım Koşulları & Tıbbi Sorumluluk Reddi',
      buttonText: isEn ? 'I Have Read and Understood' : 'Okudum, Anladım',
      sections: isEn
          ? const [
              {
                'heading': '1. Not Medical Advice (Medical Disclaimer)',
                'body':
                    'Go Sip is developed solely to encourage healthy hydration habits and remind you to drink water. No calculations, notifications, or tips in the app replace professional medical diagnosis, treatment, or physician advice.',
              },
              {
                'heading': '2. Special Medical Conditions',
                'body':
                    'If you have kidney disease, cardiovascular conditions, pregnancy, breastfeeding, or a medical condition requiring fluid restriction or increase, always follow your physician’s explicit guidance rather than app recommendations.',
              },
              {
                'heading': '3. Daily Goal Estimate',
                'body':
                    'The suggested daily water goal is a general wellness estimate based on your weight, age, and gender (typically around 31–35 ml per kg of body weight). Individual needs vary with activity, climate, and diet, and you can edit your target at any time in Settings.',
              },
            ]
          : const [
              {
                'heading': '1. Tıbbi Tavsiye Değildir (Medical Disclaimer)',
                'body':
                    'İçsene yalnızca genel sağlıklı yaşam alışkanlığı kazandırma ve su içmeyi hatırlatma amacıyla geliştirilmiştir. Uygulama içerisindeki hiçbir hesaplama, bildirim veya ipucu tıbbi teşhis, tedavi veya hekim tavsiyesi yerine geçmez.',
              },
              {
                'heading': '2. Özel Sağlık Durumları',
                'body':
                    'Böbrek yetmezliği, kalp rahatsızlığı, gebelik, emzirme veya doktor tarafından sıvı kısıtlaması/artırımı önerilen özel bir tıbbi durumunuz varsa, uygulamanın önerdiği hedefler yerine mutlaka uzman doktorunuzun belirttiği günlük sıvı miktarını esas alınız.',
              },
              {
                'heading': '3. Günlük Hedef Tahmini',
                'body':
                    'Uygulamadaki önerilen günlük su hedefi, kilonuz, yaşınız ve cinsiyetinize göre hesaplanan genel bir sağlıklı yaşam tahminidir (genellikle kilo başına 31–35 ml civarı). Günlük su ihtiyacı aktivite, iklim ve beslenmeye göre değişir; hedefinizi Ayarlar ekranından dilediğiniz zaman düzenleyebilirsiniz.',
              },
            ],
    );
  }

  static void _showLegalModal(
    BuildContext context, {
    required bool isDark,
    required String emoji,
    required String title,
    required List<Map<String, String>> sections,
    String buttonText = 'Okudum, Anladım',
    String? webLinkLabel,
    VoidCallback? onWebLinkTap,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: isDark ? const Color(0xFF1C2541) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final double navBarHeight = math.max(
          MediaQuery.of(ctx).viewPadding.bottom,
          MediaQuery.of(ctx).padding.bottom,
        );
        final double bottomPadding = navBarHeight > 0 ? navBarHeight + 14 : 20.0;

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.92,
          builder: (_, scrollController) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, bottomPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                    Center(
                      child: Container(
                        width: 48,
                        height: 5,
                        decoration: BoxDecoration(
                          color: isDark ? Colors.grey.shade700 : Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(emoji, style: const TextStyle(fontSize: 24)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Expanded(
                      child: ListView.separated(
                        controller: scrollController,
                        itemCount: sections.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, idx) {
                          final item = sections[idx];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0B132B) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark ? const Color(0xFF3A506B) : primary.withValues(alpha: 0.2),
                                width: 0.8,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item['heading'] ?? '',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item['body'] ?? '',
                                  style: TextStyle(
                                    fontSize: 12,
                                    height: 1.45,
                                    color: isDark ? const Color(0xFFCBD5E1) : Colors.grey.shade800,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    if (webLinkLabel != null && onWebLinkTap != null) ...[
                      const SizedBox(height: 6),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton.icon(
                          onPressed: onWebLinkTap,
                          icon: const Icon(Icons.open_in_new_rounded, size: 16),
                          label: Text(webLinkLabel, style: const TextStyle(fontSize: 12.5)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        child: Text(
                          buttonText,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).colorScheme.primary;
    final isEn = Provider.of<WaterProvider>(context).language == 'en';

    return SettingsCardWrapper(
      title: isEn ? 'Legal Information, Privacy & KVKK 🔒' : 'Yasal Bilgiler, KVKK ve Gizlilik 🔒',
      titleTrailing: Icon(Icons.verified_user_outlined, color: primary),
      children: [
        Text(
          isEn
              ? 'Go Sip never transfers your data to external servers; 100% of your information is stored on your device.'
              : 'İçsene verilerinizi hiçbir dış sunucuya aktarmaz; tüm bilgileriniz %100 cihazınızda saklanır.',
          style: TextStyle(
            fontSize: 11.5,
            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 14),
        _buildLegalTile(
          context,
          isDark: isDark,
          icon: Icons.privacy_tip_outlined,
          title: isEn ? 'Privacy Policy & Clarification Text' : 'Gizlilik Politikası & KVKK Aydınlatma Metni',
          subtitle: isEn
              ? 'Data processing, local storage, health permissions, and deletion rights.'
              : 'Veri işleme, yerel depolama, sağlık izinleri ve silme haklarınız.',
          onTap: () => showPrivacyPolicyModal(context, isDark: isDark, isEn: isEn),
        ),
        const Divider(height: 16, thickness: 0.5),
        _buildLegalTile(
          context,
          isDark: isDark,
          icon: Icons.open_in_new_rounded,
          title: isEn ? 'Privacy Policy Website' : 'Gizlilik Politikası (Web Sayfası)',
          subtitle: 'cosskun.github.io/hydro_reminder/privacy.html',
          onTap: () => openPrivacyPolicyWeb(isEn),
        ),
        const Divider(height: 16, thickness: 0.5),
        _buildLegalTile(
          context,
          isDark: isDark,
          icon: Icons.medical_information_outlined,
          title: isEn ? 'Medical Disclaimer & Goal Info' : 'Tıbbi Sorumluluk Reddi & Hedef Bilgisi',
          subtitle: isEn
              ? 'General hydration estimate and health disclaimer.'
              : 'Genel hidrasyon tahmini ve sağlık uyarısı.',
          onTap: () => showMedicalDisclaimerModal(context, isDark: isDark, isEn: isEn),
        ),
      ],
    );
  }

  Widget _buildLegalTile(
    BuildContext context, {
    required bool isDark,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.grey.shade500 : Colors.grey.shade400,
            ),
          ],
        ),
      ),
    );
  }
}
