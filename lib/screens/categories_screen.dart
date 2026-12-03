import 'package:flutter/material.dart';
import '../utils/theme_provider.dart';
import 'search_results_screen.dart';

class CategoryGroup {
  final String title;
  final IconData icon;
  final List<Map<String, String>> items;

  const CategoryGroup({
    required this.title,
    required this.icon,
    required this.items,
  });
}

/// Tab "Thể loại" phân nhóm khoa học kèm tìm nhanh thể loại.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final TextEditingController _filterController = TextEditingController();
  String _filterQuery = '';

  static const List<CategoryGroup> _groups = [
    CategoryGroup(
      title: 'Nổi bật & Xu hướng',
      icon: Icons.local_fire_department_outlined,
      items: [
        {'name': 'Truyện Hot', 'key': 'trending'},
        {'name': 'Truyện mới', 'key': 'new updates'},
        {'name': 'Truyện Full', 'key': 'completed'},
        {'name': 'Truyện tranh', 'key': 'comics'},
        {'name': 'Tiên Hiệp Hay', 'key': 'best xianxia'},
        {'name': 'Kiếm Hiệp Hay', 'key': 'best wuxia'},
        {'name': 'Ngôn Tình Hay', 'key': 'best romance'},
        {'name': 'Truyện Teen Hay', 'key': 'best teen fiction'},
      ],
    ),
    CategoryGroup(
      title: 'Tiên hiệp, Kiếm hiệp & Huyền huyễn',
      icon: Icons.auto_awesome_outlined,
      items: [
        {'name': 'Tiên Hiệp', 'key': 'xianxia'},
        {'name': 'Kiếm Hiệp', 'key': 'wuxia'},
        {'name': 'Huyền Huyễn', 'key': 'fantasy'},
        {'name': 'Dị Giới', 'key': 'isekai'},
        {'name': 'Dị Năng', 'key': 'supernatural'},
        {'name': 'Khoa Huyễn', 'key': 'science fiction'},
        {'name': 'Hệ Thống', 'key': 'system'},
        {'name': 'Mạt Thế', 'key': 'apocalypse'},
        {'name': 'Võng Du', 'key': 'virtual reality'},
      ],
    ),
    CategoryGroup(
      title: 'Ngôn tình & Đời sống',
      icon: Icons.favorite_border_rounded,
      items: [
        {'name': 'Ngôn Tình', 'key': 'romance'},
        {'name': 'Ngôn Tình Sủng', 'key': 'sweet romance'},
        {'name': 'Ngôn Tình Ngược', 'key': 'angst romance'},
        {'name': 'Ngôn Tình Hài', 'key': 'romcom'},
        {'name': 'Đô Thị', 'key': 'urban'},
        {'name': 'Xuyên Không', 'key': 'time travel'},
        {'name': 'Trọng Sinh', 'key': 'reincarnation'},
        {'name': 'Cung Đấu', 'key': 'palace intrigue'},
        {'name': 'Gia Đấu', 'key': 'family drama'},
        {'name': 'Điền Văn', 'key': 'farming life'},
        {'name': 'Cổ Đại', 'key': 'ancient'},
        {'name': 'Nữ Cường', 'key': 'strong female lead'},
        {'name': 'Hài Hước', 'key': 'comedy'},
      ],
    ),
    CategoryGroup(
      title: 'Trinh thám, Kinh dị & Lịch sử',
      icon: Icons.psychology_outlined,
      items: [
        {'name': 'Trinh Thám', 'key': 'mystery'},
        {'name': 'Linh Dị', 'key': 'horror'},
        {'name': 'Thám Hiểm', 'key': 'adventure'},
        {'name': 'Lịch Sử', 'key': 'history'},
        {'name': 'Quân Sự', 'key': 'military'},
        {'name': 'Quan Trường', 'key': 'politics'},
        {'name': 'Phương Tây', 'key': 'western'},
      ],
    ),
    CategoryGroup(
      title: 'Văn học & Sách ngắn',
      icon: Icons.menu_book_outlined,
      items: [
        {'name': 'Việt Nam', 'key': 'vietnamese'},
        {'name': 'Truyện Ngắn', 'key': 'short stories'},
        {'name': 'Đoản Văn', 'key': 'flash fiction'},
        {'name': 'Light Novel', 'key': 'light novel'},
        {'name': 'Review sách', 'key': 'book review'},
        {'name': 'Khác', 'key': 'general'},
      ],
    ),
  ];

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  void _openCategory(String name, String key) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchResultsScreen(query: name, categorySearchKey: key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = _filterQuery.trim().toLowerCase();

    final filteredGroups = _groups
        .map((g) {
          final matched = query.isEmpty
              ? g.items
              : g.items
                  .where((i) =>
                      i['name']!.toLowerCase().contains(query) ||
                      i['key']!.toLowerCase().contains(query))
                  .toList();
          return CategoryGroup(title: g.title, icon: g.icon, items: matched);
        })
        .where((g) => g.items.isNotEmpty)
        .toList();

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Thể loại',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary(isDark),
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Khám phá sách và truyện theo chủ đề bạn yêu thích',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _filterController,
                      onChanged: (v) => setState(() => _filterQuery = v),
                      decoration: InputDecoration(
                        hintText: 'Lọc nhanh thể loại...',
                        prefixIcon: Icon(Icons.search_rounded, color: AppColors.textMuted(isDark), size: 20),
                        suffixIcon: _filterQuery.isNotEmpty
                            ? IconButton(
                                icon: Icon(Icons.clear_rounded, size: 18, color: AppColors.textMuted(isDark)),
                                onPressed: () {
                                  _filterController.clear();
                                  setState(() => _filterQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (filteredGroups.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Text(
                    'Không tìm thấy thể loại phù hợp.',
                    style: TextStyle(color: AppColors.textMuted(isDark)),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final group = filteredGroups[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(group.icon, size: 18, color: AppColors.primary(isDark)),
                                const SizedBox(width: 8),
                                Text(
                                  group.title,
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: group.items.map((item) {
                                return ActionChip(
                                  label: Text(item['name']!),
                                  labelStyle: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: AppColors.textPrimary(isDark),
                                  ),
                                  backgroundColor: AppColors.surface(isDark),
                                  side: BorderSide(color: AppColors.border(isDark)),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                  onPressed: () => _openCategory(item['name']!, item['key']!),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      );
                    },
                    childCount: filteredGroups.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
