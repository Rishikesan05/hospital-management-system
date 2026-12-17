import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

// Screen 12 - Change Password Modal
Future<void> showChangePasswordModal(BuildContext context, AppState state) {
  final userCtrl = TextEditingController(text: state.session?.username ?? '');
  final currentCtrl = TextEditingController();
  final newCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();
  final isSignedIn = state.session != null;

  return showDialog(
    context: context,
    barrierColor: const Color(0x730F172A),
    builder: (ctx) {
      String? errorText;
      return StatefulBuilder(
        builder: (ctx, setState) {
          return Dialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                            const SizedBox(height: 2),
                            Text(
                              isSignedIn
                                  ? 'Signed in as ${state.session!.fullName} (${state.session!.role})'
                                  : 'Verify your account credentials to update password',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Close', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    if (errorText != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: AppColors.dangerBg,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.dangerBorder),
                        ),
                        child: Text(errorText!, style: const TextStyle(fontSize: 12, color: AppColors.dangerText)),
                      ),
                    ],
                    if (!isSignedIn) ...[
                      const Text('Username', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      TextField(
                        controller: userCtrl,
                        autofillHints: const [AutofillHints.username],
                        decoration: const InputDecoration(hintText: 'Enter your staff username'),
                      ),
                      const SizedBox(height: 14),
                    ],
                    const Text('Current Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    TextField(controller: currentCtrl, obscureText: true, autofillHints: const [AutofillHints.password]),
                    const SizedBox(height: 14),
                    const Text('New Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    TextField(controller: newCtrl, obscureText: true, autofillHints: const [AutofillHints.newPassword]),
                    const SizedBox(height: 14),
                    const Text('Confirm New Password', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
                    const SizedBox(height: 6),
                    TextField(controller: confirmCtrl, obscureText: true, autofillHints: const [AutofillHints.newPassword]),
                    const SizedBox(height: 10),
                    const Text(
                      'Use at least 8 characters with uppercase, lowercase, and a number.',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const Divider(height: 28),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        OutlinedButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
                        const SizedBox(width: 10),
                        ElevatedButton(
                          onPressed: () async {
                            final err = await state.changePassword(
                              currentCtrl.text,
                              newCtrl.text,
                              confirmCtrl.text,
                              usernameOverride: isSignedIn ? null : userCtrl.text,
                            );
                            if (err != null) {
                              setState(() => errorText = err);
                            } else if (ctx.mounted) {
                              Navigator.of(ctx).pop();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Password updated successfully. Use your new password next time you sign in.')),
                              );
                            }
                          },
                          child: const Text('Update Password'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

// Screen 13 - Session Timeout Warning Overlay
class SessionTimeoutOverlay extends StatelessWidget {
  final AppState state;

  const SessionTimeoutOverlay({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final mins = (state.timeoutSecondsLeft ~/ 60).toString().padLeft(2, '0');
    final secs = (state.timeoutSecondsLeft % 60).toString().padLeft(2, '0');

    return Container(
      color: const Color(0x730F172A),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(24),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 10,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(color: AppColors.warningBg, shape: BoxShape.circle),
                      child: const Icon(Icons.schedule_rounded, size: 20, color: AppColors.warningText),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Session Timeout Warning', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.ink)),
                        Text('Inactivity detected on workstation', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 24),
                const Text(
                  'Your session will expire automatically after 15 minutes of inactivity. Save any open clinical notes or stay signed in to continue working.',
                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.warningBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Time remaining before logout', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.warningText)),
                      Text('$mins:$secs', style: AppTheme.mono(size: 18, weight: FontWeight.w700, color: AppColors.warningText)),
                    ],
                  ),
                ),
                const Divider(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(onPressed: state.logout, child: const Text('Logout Now')),
                    const SizedBox(width: 10),
                    ElevatedButton(onPressed: state.staySignedIn, child: const Text('Stay Signed In')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
