import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../models/book.dart';
import '../utils/theme_provider.dart';

class BookCard extends StatelessWidget {
  final Book book;
  final VoidCallback onTap;

  const BookCard({super.key, required this.book, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = AppColors.primary(isDark);
    final isTruyen = book.publisher == 'TruyenFull';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface(isDark),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(isDark)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Bìa sách tỷ lệ chuẩn 2:3
                Hero(
                  tag: 'book_cover_${book.id}',
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(isDark ? 0.35 : 0.12),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: book.thumbnail.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: book.thumbnail,
                              width: 72,
                              height: 108,
                              fit: BoxFit.cover,
                              placeholder: (context, url) => _coverPlaceholder(isDark),
                              errorWidget: (context, url, error) => _coverPlaceholder(isDark),
                            )
                          : _coverPlaceholder(isDark),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary(isDark),
                          height: 1.28,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.authors.isNotEmpty ? book.authors.join(', ') : 'Không rõ tác giả',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                      if (book.description.trim().isNotEmpty &&
                          book.description != 'Không có mô tả') ...[
                        const SizedBox(height: 6),
                        Text(
                          book.description.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted(isDark),
                            height: 1.35,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isTruyen
                                  ? AppColors.primarySoft(isDark)
                                  : AppColors.surfaceAlt(isDark),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isTruyen ? 'Truyện Chữ' : 'Google Books',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: isTruyen ? primary : AppColors.textSecondary(isDark),
                              ),
                            ),
                          ),
                          if (book.rating > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.star_rounded, size: 15, color: AppColors.star),
                                const SizedBox(width: 2),
                                Text(
                                  book.rating.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                ),
                              ],
                            ),
                          if (book.pageCount > 0)
                            Text(
                              '${book.pageCount} trang',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: AppColors.textMuted(isDark),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _coverPlaceholder(bool isDark) {
    return Container(
      width: 72,
      height: 108,
      color: AppColors.surfaceAlt(isDark),
      child: Icon(
        Icons.menu_book_rounded,
        color: AppColors.textMuted(isDark),
        size: 26,
      ),
    );
  }
}
