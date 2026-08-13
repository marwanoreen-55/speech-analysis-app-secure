import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CustomUploadButton extends StatelessWidget {
  final VoidCallback onTap;
  final String? fileName;

  const CustomUploadButton({
    super.key,
    required this.onTap,
    this.fileName,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = fileName != null;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
        decoration: BoxDecoration(
          color: hasFile
              ? AppTheme.primaryColor.withOpacity(0.08)
              : AppTheme.cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasFile ? AppTheme.primaryColor : Colors.grey.shade300,
            width: 1.5,
            style: BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Icon(
              hasFile ? Icons.check_circle_rounded : Icons.upload_file_rounded,
              size: 48,
              color: hasFile ? AppTheme.secondaryColor : AppTheme.primaryColor,
            ),
            const SizedBox(height: 12),
            Text(
              hasFile ? fileName! : 'Tap to upload a video',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 15,
                color: AppTheme.textDark,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
            if (!hasFile) ...[
              const SizedBox(height: 4),
              const Text(
                'MP4, MOV — short clips work best',
                style: AppTheme.subheading,
              ),
            ]
          ],
        ),
      ),
    );
  }
}
