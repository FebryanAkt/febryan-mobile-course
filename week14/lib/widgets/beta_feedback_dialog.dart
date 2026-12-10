import 'package:flutter/material.dart';

/// Dialog umpan balik beta.
///
/// Mengembalikan rating 1..5 (int) atau `null` bila tester menutup dialog tanpa
/// mengirim. Isi komentar bebas tidak pernah dikirim ke Analytics; hanya rating
/// dan nama layar yang termasuk katalog event non-sensitif.
Future<int?> showBetaFeedbackDialog(BuildContext context) {
  return showDialog<int>(
    context: context,
    builder: (dialogContext) => const _BetaFeedbackDialog(),
  );
}

class _BetaFeedbackDialog extends StatefulWidget {
  const _BetaFeedbackDialog();

  @override
  State<_BetaFeedbackDialog> createState() => _BetaFeedbackDialogState();
}

class _BetaFeedbackDialogState extends State<_BetaFeedbackDialog> {
  int _rating = 4;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('beta-feedback-dialog'),
      title: const Text('Umpan Balik Beta'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Seberapa puas Anda dengan build beta ini?'),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var value = 1; value <= 5; value++)
                IconButton(
                  key: Key('beta-rating-$value'),
                  tooltip: '$value bintang',
                  onPressed: () => setState(() => _rating = value),
                  icon: Icon(
                    value <= _rating ? Icons.star : Icons.star_border,
                    color: Colors.amber.shade700,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Hanya rating dan nama layar yang dikirim. Jangan kirim data '
            'pribadi melalui aplikasi.',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('beta-feedback-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('beta-feedback-submit'),
          onPressed: () => Navigator.of(context).pop(_rating),
          child: const Text('Kirim'),
        ),
      ],
    );
  }
}
