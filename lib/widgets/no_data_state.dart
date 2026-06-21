import 'package:flutter/material.dart';

/// Shows a no-data state with an icon and message
class NoDataState extends StatelessWidget {
  final String title;
  final String? description;
  final VoidCallback? onRetry;

  const NoDataState({
    required this.title,
    this.description,
    this.onRetry,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.inbox,
            size: 64,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
            textAlign: TextAlign.center,
          ),
          if (description != null) ...[
            SizedBox(height: 8),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                description!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.grey[600],
                    ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          if (onRetry != null) ...[
            SizedBox(height: 24),
            TextButton(
              onPressed: onRetry,
              child: Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }
}
