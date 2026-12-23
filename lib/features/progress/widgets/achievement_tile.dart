import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/ui.dart';
import '../domain/progression.dart';

class AchievementTile extends StatelessWidget {
  const AchievementTile({super.key, required this.achievement});

  final Achievement achievement;

  @override
  Widget build(BuildContext context) {
    final a = achievement;
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor:
            a.unlocked ? GameColors.gold : scheme.surfaceContainerHighest,
        foregroundColor: a.unlocked ? Colors.black : scheme.outline,
        child: Icon(a.unlocked ? Icons.emoji_events : Icons.lock_outline),
      ),
      title: Text(a.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a.description),
          if (!a.unlocked) ...[
            const SizedBox(height: 6),
            ProgressBar(
              value: a.fraction,
              color: scheme.primary,
              animate: false,
              height: 5,
            ),
          ],
        ],
      ),
    );
  }
}
