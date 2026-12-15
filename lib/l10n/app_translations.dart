class AppTranslations {
  static const Map<String, Map<String, String>> _values = {
    'tr': {
      // General & Navigation
      'app_name': 'HydroSoft',
      'tab_dashboard': 'Ana Sayfa',
      'tab_history': 'Geçmiş & Analiz',
      'tab_alarms': 'Alarmlar',
      'tab_settings': 'Ayarlar',

      // Dashboard
      'greeting': 'Merhaba 👋',
      'how_are_you': 'Bugün nasılsın?',
      'daily_goal': 'Hedef',
      'today_consumed': 'Bugün',
      'remaining': 'Kalan',
      'quick_add': 'Hızlı Ekle 💧',
      'long_press_delete': 'Basılı tutarak kaldırabilirsiniz',
      'custom_beverage': 'Özel Sıvı',
      'boost_workout': 'Spor bonusu +500',
      'boost_hot_weather': 'Sıcak bonusu +300',

      // Streak Freeze & Celebration
      'streak_shield_title': 'Seri Kurtarma Kalkanı!',
      'streak_shield_desc': 'Dün hedefini kaçırdın. 1 kalkan kullanarak serini koru!',
      'streak_shield_btn': 'Kurtar',
      'streak_shield_recovered': '🛡️ Harika! Seri kalkanı kullanıldı ve seriniz korundu!',
      'streak_shield_active': 'Adet Aktif',
      'streak_shield_expl': 'Her hafta 1 ücretsiz kalkan yenilenir. Bir günü kaçırırsanız, ertesi gün uygulamayı açtığınızda otomatik kullanılır.',
      'streak_shield_auto': '🛡️ Dün hedef kaçtı, 1 kalkan otomatik kullanıldı. Serin korundu!',
      'goal_celebration_snack': 'Harikasın! Bugünkü su hedefini başarıyla tamamladın! 🥳💧',

      // History & Analytics
      'history_title': 'Özet & Analiz 📊',
      'daily_avg': 'Günlük Ortalama',
      'current_streak': 'Mevcut Seri',
      'active_days': 'aktif günlerde',
      'achieving_goal': 'hedefe ulaşma',
      'badges_title': 'Başarı Rozetleri 🏆',
      'badges_unlocked': 'kazanıldı',
      'logs_title': 'Su İçme Geçmişi 📜',

      // Alarms
      'alarms_title': 'Su Hatırlatıcıları ⏰',
      'alarms_empty_title': 'Henüz planlanmış alarm yok',
      'alarms_empty_subtitle': 'Günün belirli saatlerinde su içmeyi hatırlatacak alarmlar ekleyin.',
      'add_alarm': 'Yeni Alarm Ekle',
      'alarm_time_for_water': 'Su Zamanı Geldi!',
      'alarm_drink_water': 'Su İçtim',

      // Alarm notifications
      'notif_alarm_title': '🚨 Su Zamanı Geldi! 💧',
      'notif_alarm_body': '{label} saati geldi! Tam ekran alarmı kapatmak için dokunun ve suyunuzu için.',
      'notif_alarm_big_title': '💧 Su İçme Vakti!',
      'notif_alarm_big_body': 'Hidrasyon hedefin seni bekliyor. Hemen bir bardak su içerek tazelen!',
      'notif_snooze_body': 'Ertelediğin su hatırlatıcısı: bir bardak su iç.',
      'notif_action_open': '🚨 Tam Ekran Alarmı Aç',
      'notif_action_log': '💧 250 ml Su İçtim',
      'notif_action_snooze': '⏰ 10 Dakika Ertele',
      'notif_test_title': 'Test Uyarısı 💧',
      'notif_test_body': 'Kapatılamayan alarm testi. Bir bardak su içelim!',
      'alarm_fallback_label': 'Su Zamanı Geldi! 💧',

      // Onboarding
      'ob_subtitle': 'Sağlıklı bir yaşam için kişisel hidrasyon asistanınız',
      'ob_profile': 'Profil Bilgileriniz',
      'ob_gender': 'Cinsiyet',
      'ob_male': 'Erkek',
      'ob_female': 'Kadın',
      'ob_other': 'Diğer',
      'ob_age': 'Yaş',
      'ob_age_unit': 'yıl',
      'ob_weight': 'Kilo',
      'ob_calculate': 'Hedefimi Hesapla',
      'ob_goal_ready': '💧 Günlük Hedefiniz Belirlendi! 💧',
      'ob_goal_note': 'Bu hedef, EFSA ve WHO kılavuzları doğrultusunda vücut kütlenize göre hesaplanmıştır.\n(Bilgilendirme amaçlıdır; tıbbi tavsiye yerine geçmez. Özel sağlık durumunuz varsa doktorunuza danışınız.)',
      'ob_start': 'Uygulamaya Başla 🚀',

      // Settings
      'settings_title': 'Ayarlar ⚙️',
      'section_language': 'Uygulama Dili',
      'section_theme': 'Görünüm ve Temalar',
      'section_mascot': 'Özel Maskot & Karakter',
      'section_widget_theme': 'Widget Teması',
      'section_notifications': 'Bildirim ve Hatırlatıcılar',
      'smart_pacing': 'Akıllı Tempo Hatırlatıcıları',
      'smart_pacing_desc': 'Tüketim hızınızı analiz edip geride kaldığınızda motive edici uyarılar gönderir.',
      'nature_sounds': 'Özel Doğa ve Meditasyon Sesleri',
      'profile_settings': 'Kişisel Hedef ve Profil',

      // Mascot Names
      'mascot_vitality': 'Canlılık Yüzleri (Klasik)',
      'mascot_cat': 'Luna (Kedi)',
      'mascot_dog': 'Kahverengi Poodle',
      'mascot_penguin': 'Kutup Pengueni',
      'mascot_panda': 'Tembel Panda',
      'mascot_squirrel': 'Fındık (Sincap)',
      'mascot_owl': 'Fındık (Sincap)',
      'mascot_plant': 'Yeşil Filiz & Doğa',

      // Theme Names
      'theme_ocean': 'Okyanus Mavisi',
      'theme_glass': 'iOS Buzlu Cam',
      'theme_neon': 'Neon Siber Gece',
      'theme_emerald': 'Zümrüt Yeşili Doğa',
      'auto_mascot_theme': '🎭 Maskota Göre Renk Teması',
      'auto_mascot_theme_desc': 'Uygulamanın butonları, arayüzü ve su çubuğu seçtiğiniz maskota göre renklensin.',
      'theme_cat': 'Gece Leylağı (Luna)',
      'theme_dog': 'Sıcak Karamel (Buddy)',
      'theme_penguin': 'Buzul Kristali (Pip)',
      'theme_panda': 'Zen Bambu (Bobo)',
      'theme_squirrel': 'Sonbahar Amberi (Fındık)',
    },
    'en': {
      // General & Navigation
      'app_name': 'HydroSoft',
      'tab_dashboard': 'Home',
      'tab_history': 'History & Stats',
      'tab_alarms': 'Alarms',
      'tab_settings': 'Settings',

      // Dashboard
      'greeting': 'Hello 👋',
      'how_are_you': 'How are you today?',
      'daily_goal': 'Goal',
      'today_consumed': 'Today',
      'remaining': 'Remaining',
      'quick_add': 'Quick Add 💧',
      'long_press_delete': 'Press and hold to remove',
      'custom_beverage': 'Custom Beverage',
      'boost_workout': 'Workout bonus +500',
      'boost_hot_weather': 'Heat bonus +300',

      // Streak Freeze & Celebration
      'streak_shield_title': 'Streak Freeze Shield!',
      'streak_shield_desc': 'You missed your goal yesterday. Use 1 shield to protect your streak!',
      'streak_shield_btn': 'Recover',
      'streak_shield_recovered': '🛡️ Great! Streak shield used and your streak is preserved!',
      'streak_shield_active': 'Active',
      'streak_shield_expl': '1 free shield every week. If you miss a day, it is used automatically when you open the app the next day.',
      'streak_shield_auto': '🛡️ You missed yesterday, so 1 shield was used. Your streak is safe!',
      'goal_celebration_snack': 'Awesome! You successfully reached your daily water goal! 🥳💧',

      // History & Analytics
      'history_title': 'Summary & Analytics 📊',
      'daily_avg': 'Daily Average',
      'current_streak': 'Current Streak',
      'active_days': 'on active days',
      'achieving_goal': 'goal reached',
      'badges_title': 'Achievements 🏆',
      'badges_unlocked': 'unlocked',
      'logs_title': 'Hydration History 📜',

      // Alarms
      'alarms_title': 'Water Reminders ⏰',
      'alarms_empty_title': 'No scheduled alarms yet',
      'alarms_empty_subtitle': 'Add smart alarms to remind you to hydrate throughout the day.',
      'add_alarm': 'Add New Alarm',
      'alarm_time_for_water': 'Time to Drink Water!',
      'alarm_drink_water': 'I Drank Water',

      // Alarm notifications
      'notif_alarm_title': '🚨 Time to Drink Water! 💧',
      'notif_alarm_body': 'Time for {label}! Tap to open the full-screen alarm and drink your water.',
      'notif_alarm_big_title': '💧 Water Time!',
      'notif_alarm_big_body': 'Your hydration goal is waiting. Refresh yourself with a glass of water!',
      'notif_snooze_body': 'Your snoozed water reminder: drink a glass of water.',
      'notif_action_open': '🚨 Open Full Screen Alarm',
      'notif_action_log': '💧 I drank 250 ml',
      'notif_action_snooze': '⏰ Snooze 10 min',
      'notif_test_title': 'Test Alert 💧',
      'notif_test_body': 'Alarm test. Let us drink a glass of water!',
      'alarm_fallback_label': 'Time to Drink Water! 💧',

      // Onboarding
      'ob_subtitle': 'Your personal hydration assistant for a healthy life',
      'ob_profile': 'Your Profile',
      'ob_gender': 'Gender',
      'ob_male': 'Male',
      'ob_female': 'Female',
      'ob_other': 'Other',
      'ob_age': 'Age',
      'ob_age_unit': 'yrs',
      'ob_weight': 'Weight',
      'ob_calculate': 'Calculate My Goal',
      'ob_goal_ready': '💧 Your Daily Goal Is Set! 💧',
      'ob_goal_note': 'This goal is based on your body weight, following EFSA and WHO guidelines.\n(For information only; it is not medical advice. If you have a health condition, please consult your doctor.)',
      'ob_start': 'Get Started 🚀',

      // Settings
      'settings_title': 'Settings ⚙️',
      'section_language': 'App Language',
      'section_theme': 'Appearance & Themes',
      'section_mascot': 'Custom Mascot Character',
      'section_widget_theme': 'Widget Theme',
      'section_notifications': 'Notifications & Reminders',
      'smart_pacing': 'Smart Adaptive Pacing',
      'smart_pacing_desc': 'Analyzes your hydration pace and sends friendly reminders when you fall behind.',
      'nature_sounds': 'Nature & Meditation Alarm Sounds',
      'profile_settings': 'Personal Target & Profile',

      // Mascot Names
      'mascot_vitality': 'Vitality Expressions (Classic)',
      'mascot_cat': 'Luna (Cat)',
      'mascot_dog': 'Brown Poodle',
      'mascot_penguin': 'Polar Penguin',
      'mascot_panda': 'Zen Panda',
      'mascot_squirrel': 'Nutty (Squirrel)',
      'mascot_owl': 'Nutty (Squirrel)',
      'mascot_plant': 'Sprout & Nature',

      // Theme Names
      'theme_ocean': 'Ocean Blue',
      'theme_glass': 'iOS Frosted Glass',
      'theme_neon': 'Neon Cyber Night',
      'theme_emerald': 'Emerald Forest',
      'auto_mascot_theme': '🎭 Mascot Color Theme',
      'auto_mascot_theme_desc': 'App buttons, interface and hydration bar adapt to your selected mascot.',
      'theme_cat': 'Night Lavender (Luna)',
      'theme_dog': 'Warm Caramel (Buddy)',
      'theme_penguin': 'Glacier Ice (Pip)',
      'theme_panda': 'Zen Bamboo (Bobo)',
      'theme_squirrel': 'Autumn Amber (Nutty)',
    },
  };

  static String get(String key, {String lang = 'tr'}) {
    return _values[lang]?[key] ?? _values['tr']?[key] ?? key;
  }
}
