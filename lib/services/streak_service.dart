import 'package:shared_preferences/shared_preferences.dart';

class StreakService {
  static const String _lastRoastDateKey = 'last_roast_date';
  static const String _currentStreakKey = 'current_streak';

  // Record that a roast happened today
  Future<void> recordRoast() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    final lastRoastStr = prefs.getString(_lastRoastDateKey);
    int currentStreak = prefs.getInt(_currentStreakKey) ?? 0;

    if (lastRoastStr != null) {
      final lastRoastDate = DateTime.parse(lastRoastStr);
      final difference = today.difference(lastRoastDate).inDays;

      if (difference == 1) {
        // Consecutive day
        currentStreak++;
      } else if (difference > 1) {
        // Streak broken
        currentStreak = 1;
      }
      // If difference == 0, already recorded today, keep current streak
    } else {
      // First time
      currentStreak = 1;
    }

    await prefs.setString(_lastRoastDateKey, today.toIso8601String());
    await prefs.setInt(_currentStreakKey, currentStreak);
  }

  // Get current streak count
  Future<int> getCurrentStreak() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_currentStreakKey) ?? 0;
  }

  // Check if user qualifies for the Survivor badge
  Future<bool> hasSurvivorBadge() async {
    final streak = await getCurrentStreak();
    return streak >= 3;
  }
}
