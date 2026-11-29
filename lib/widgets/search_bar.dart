// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart';
import 'package:ip_notices/services/locator.dart';
import 'package:ip_notices/services/theme_service.dart';

class SearchBar extends StatelessWidget {
  const SearchBar({
    super.key,
    required this.searchController,
    required this.searchFocusNode,
    required this.onChanged,
  });

  final TextEditingController searchController;
  final FocusNode searchFocusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final themeService = locator<ThemeService>();
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 20.0),
        child: CupertinoSearchTextField(
          controller: searchController,
          focusNode: searchFocusNode,
          onChanged: onChanged,
          onSubmitted: onChanged,
          autocorrect: true,
          style: TextStyle(
            color: themeService.onBackground(context),
          ),
        ),
      ),
    );
  }
}
