import 'package:flutter/material.dart';
import '../utils/theme_provider.dart';

/// Skeleton loading mượt mà không cần thêm dependency ngoài.
class ShimmerBox extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseColor = isDark ? AppColors.darkSurfaceAlt : AppColors.lightSurfaceAlt;
    final highlightColor = isDark ? const Color(0xFF32323A) : const Color(0xFFE7E1D7);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(baseColor, highlightColor, _controller.value),
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

/// Skeleton dạng danh sách thẻ sách ngang (cho SearchResultsScreen).
class BookListSkeleton extends StatelessWidget {
  final int itemCount;
  const BookListSkeleton({super.key, this.itemCount = 6});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: itemCount,
      itemBuilder: (_, __) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface(isDark),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border(isDark)),
        ),
        child: const Row(
          children: [
            ShimmerBox(width: 72, height: 108, borderRadius: 10),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ShimmerBox(width: double.infinity, height: 16, borderRadius: 6),
                  SizedBox(height: 8),
                  ShimmerBox(width: 140, height: 13, borderRadius: 6),
                  SizedBox(height: 12),
                  ShimmerBox(width: double.infinity, height: 11, borderRadius: 6),
                  SizedBox(height: 6),
                  ShimmerBox(width: 90, height: 22, borderRadius: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton dạng poster sách dọc cuộn ngang (cho HomeScreen).
class BookPosterRowSkeleton extends StatelessWidget {
  final int itemCount;
  const BookPosterRowSkeleton({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (_, __) => const SizedBox(
        width: 126,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ShimmerBox(width: 126, height: 184, borderRadius: 12),
            SizedBox(height: 10),
            ShimmerBox(width: 110, height: 13, borderRadius: 6),
            SizedBox(height: 6),
            ShimmerBox(width: 76, height: 11, borderRadius: 6),
          ],
        ),
      ),
    );
  }
}
