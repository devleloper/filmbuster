import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/router/back_navigation.dart';
import '../../../../core/utils/device_detector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/navigation/app_tab.dart';
import '../../../widgets/navigation/shell_focus_scope.dart';
import '../bloc/search_cubit.dart';
import '../widgets/search_field.dart';
import '../widgets/search_results.dart';

class SearchLayout extends StatefulWidget {
  const SearchLayout({super.key, this.isDemo = true});

  /// Whether the films come from the bundled catalogue.
  final bool isDemo;

  @override
  State<SearchLayout> createState() => _SearchLayoutState();
}

class _SearchLayoutState extends State<SearchLayout> {
  final _query = TextEditingController();
  final _searchFieldFocusNode = FocusNode();
  final _firstResultFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // On touch the keyboard would cover the suggested films.
      if (!_isTouch && _searchFieldFocusNode.context != null) {
        _searchFieldFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _query.dispose();
    _searchFieldFocusNode.dispose();
    _firstResultFocusNode.dispose();
    super.dispose();
  }

  bool get _isTouch => DeviceDetector.inputKindOf(context) == InputKind.touch;

  /// Goes back to the films on the page and to the query they answer.
  void _cancelTyping() {
    switch (context.read<SearchCubit>().state) {
      case SearchInitial():
        _query.clear();
      case SearchSuccess(:final query) || SearchFailure(:final query):
        _query.text = query;
      case SearchLoading():
    }
    _searchFieldFocusNode.unfocus();
  }

  void _clear() {
    _query.clear();
    context.read<SearchCubit>().search('');
    _searchFieldFocusNode.requestFocus();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    ShellFocusScope.registerEntry(
      context,
      AppTab.search,
      _searchFieldFocusNode,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final suggestionsTitle = widget.isDemo
        ? l10n.homeOpenMovies
        : l10n.homePopular;
    final hasKeyboard = _isTouch && ResponsiveLayout.of(context).isCompact;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: ScreenLight(
        child: FocusTraversalGroup(
          child: _EscapeReturnsToField(
            searchFieldFocusNode: _searchFieldFocusNode,
            child: ListenableBuilder(
              listenable: _searchFieldFocusNode,
              builder: (context, _) {
                final isTyping = hasKeyboard && _searchFieldFocusNode.hasFocus;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SearchHeader(
                      onCancel: isTyping ? _cancelTyping : null,
                      controller: _query,
                      searchFieldFocusNode: _searchFieldFocusNode,
                      firstResultFocusNode: _firstResultFocusNode,
                    ),
                    Expanded(
                      child: SearchResults(
                        firstResultFocusNode: _firstResultFocusNode,
                        suggestionsTitle: suggestionsTitle,
                        isDense: isTyping,
                        onClear: _clear,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Escape or Back from the results returns to the search field; from the
/// search field it leaves Search for Home.
class _EscapeReturnsToField extends StatelessWidget {
  const _EscapeReturnsToField({
    required this.searchFieldFocusNode,
    required this.child,
  });

  final FocusNode searchFieldFocusNode;
  final Widget child;

  void _onEscape(BuildContext context) {
    if (searchFieldFocusNode.hasPrimaryFocus) {
      context.popOrGoHome();
    } else {
      searchFieldFocusNode.requestFocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            _onEscape(context),
        const SingleActivator(LogicalKeyboardKey.goBack): () =>
            _onEscape(context),
      },
      child: child,
    );
  }
}

class _SearchHeader extends StatelessWidget {
  const _SearchHeader({
    required this.controller,
    required this.searchFieldFocusNode,
    required this.firstResultFocusNode,
    required this.onCancel,
  });

  final TextEditingController controller;
  final FocusNode searchFieldFocusNode;
  final FocusNode firstResultFocusNode;
  final VoidCallback? onCancel;

  /// Goes to the first film found, or to whatever the page shows instead.
  void _leaveDownwards() {
    // A node keeps the context of a widget that has left the page.
    if (firstResultFocusNode.context?.mounted ?? false) {
      firstResultFocusNode.requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.focusInDirection(
        TraversalDirection.down,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final layout = ResponsiveLayout.of(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): _leaveDownwards,
      },
      child: Padding(
        padding:
            layout.pageMargins +
            EdgeInsets.only(
              top: math.max(
                MediaQuery.paddingOf(context).top + AppSpacing.sm,
                layout.isCompact ? 48 : 52,
              ),
            ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                context.l10n.searchTitle,
                style: layout.isCompact
                    ? AppTextStyles.screen
                    : AppTextStyles.screenLarge,
              ),
            ),
            SizedBox(height: layout.isCompact ? AppSpacing.xl : 18),
            SearchField(
              controller: controller,
              focusNode: searchFieldFocusNode,
              onSubmit: context.read<SearchCubit>().search,
              onCancel: onCancel,
            ),
          ],
        ),
      ),
    );
  }
}
