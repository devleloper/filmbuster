import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/router/back_navigation.dart';
import '../../../../core/utils/device_detector.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../l10n/l10n.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/ambient/screen_light.dart';
import '../../../widgets/navigation/app_tab.dart';
import '../../../widgets/navigation/shell_focus_scope.dart';
import '../bloc/search_cubit.dart';
import '../services/voice_search_service.dart';
import '../widgets/search_field.dart';
import '../widgets/search_results.dart';
import '../widgets/virtual_keyboard.dart';
import '../widgets/voice_search_sheet.dart';

class SearchLayout extends StatefulWidget {
  const SearchLayout({super.key, this.isDemo = true, this.voiceSearchEngine});

  /// Whether the films come from the bundled catalogue.
  final bool isDemo;

  /// Optional voice search engine override for testing.
  final VoiceSearchEngine? voiceSearchEngine;

  @override
  State<SearchLayout> createState() => _SearchLayoutState();
}

class _SearchLayoutState extends State<SearchLayout> {
  final _query = TextEditingController();
  final _searchFieldFocusNode = FocusNode();
  final _firstResultFocusNode = FocusNode();
  bool _virtualKeyboardVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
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

  bool get _isRemote =>
      DeviceDetector.inputKindOf(context) == InputKind.directional ||
      AppConfig.forceLeanback;

  /// Goes back to the films on the page and to the query they answer.
  void _cancelTyping() {
    final cubit = context.read<SearchCubit>();
    cubit.cancelPendingSearch();
    switch (cubit.state) {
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
    unawaited(context.read<SearchCubit>().search(''));
    _searchFieldFocusNode.requestFocus();
  }

  void _submitQuery(String text) {
    if (_virtualKeyboardVisible) {
      setState(() => _virtualKeyboardVisible = false);
    }
    unawaited(context.read<SearchCubit>().search(text));
  }

  void _onHistoryTap(String term) {
    _query.value = TextEditingValue(
      text: term,
      selection: TextSelection.collapsed(offset: term.length),
    );
    _submitQuery(term);
  }

  Future<void> _openVoiceSearch() async {
    final transcript = await showVoiceSearchSheet(
      context,
      engine: widget.voiceSearchEngine,
    );
    if (!mounted || transcript == null || transcript.trim().isEmpty) return;
    final clean = transcript.trim();
    _query.value = TextEditingValue(
      text: clean,
      selection: TextSelection.collapsed(offset: clean.length),
    );
    _submitQuery(clean);
  }

  void _toggleVirtualKeyboard() {
    setState(() => _virtualKeyboardVisible = !_virtualKeyboardVisible);
  }

  void _dismissVirtualKeyboard() {
    if (!_virtualKeyboardVisible) return;
    setState(() => _virtualKeyboardVisible = false);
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
    final cubit = context.read<SearchCubit>();
    final suggestionsTitle = widget.isDemo
        ? l10n.homeOpenMovies
        : l10n.homePopular;
    final hasKeyboard = _isTouch && ResponsiveLayout.of(context).isCompact;
    final showRemoteKeyboard = _isRemote && _virtualKeyboardVisible;

    return Scaffold(
      body: ScreenLight(
        child: FocusTraversalGroup(
          child: _EscapeReturnsToField(
            searchFieldFocusNode: _searchFieldFocusNode,
            isVirtualKeyboardOpen: showRemoteKeyboard,
            onDismissVirtualKeyboard: _dismissVirtualKeyboard,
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
                      onChanged: cubit.onQueryChanged,
                      onSubmit: _submitQuery,
                      onVoicePressed: _openVoiceSearch,
                      onKeyboardToggle: _isRemote
                          ? _toggleVirtualKeyboard
                          : null,
                      isVirtualKeyboardOpen: showRemoteKeyboard,
                    ),
                    AnimatedSize(
                      duration: AppMotion.of(context, AppDurations.medium),
                      curve: Curves.easeOutCubic,
                      child: showRemoteKeyboard
                          ? Padding(
                              padding:
                                  ResponsiveLayout.of(context).pageMargins +
                                  const EdgeInsets.only(top: AppSpacing.md),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: ResponsiveLayout.maxResultsWidth,
                                ),
                                child: FilmbusterVirtualKeyboard(
                                  controller: _query,
                                  initialLanguageCode: Localizations.localeOf(
                                    context,
                                  ).languageCode,
                                  onQueryChanged: cubit.onQueryChanged,
                                  onSubmit: _submitQuery,
                                  onVoicePressed: _openVoiceSearch,
                                  onDismiss: _dismissVirtualKeyboard,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Expanded(
                      child: SearchResults(
                        firstResultFocusNode: _firstResultFocusNode,
                        suggestionsTitle: suggestionsTitle,
                        isDense: isTyping || showRemoteKeyboard,
                        onClear: _clear,
                        onHistoryTap: _onHistoryTap,
                        onClearHistory: () => unawaited(cubit.clearHistory()),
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

/// Escape or Back from the virtual keyboard closes it; from the results it
/// returns to the search field; from the search field it leaves Search for Home.
class _EscapeReturnsToField extends StatelessWidget {
  const _EscapeReturnsToField({
    required this.searchFieldFocusNode,
    required this.isVirtualKeyboardOpen,
    required this.onDismissVirtualKeyboard,
    required this.child,
  });

  final FocusNode searchFieldFocusNode;
  final bool isVirtualKeyboardOpen;
  final VoidCallback onDismissVirtualKeyboard;
  final Widget child;

  void _onEscape(BuildContext context) {
    if (isVirtualKeyboardOpen) {
      onDismissVirtualKeyboard();
    } else if (searchFieldFocusNode.hasPrimaryFocus) {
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
    required this.onChanged,
    required this.onSubmit,
    required this.onVoicePressed,
    required this.onKeyboardToggle,
    required this.isVirtualKeyboardOpen,
  });

  final TextEditingController controller;
  final FocusNode searchFieldFocusNode;
  final FocusNode firstResultFocusNode;
  final VoidCallback? onCancel;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onVoicePressed;
  final VoidCallback? onKeyboardToggle;
  final bool isVirtualKeyboardOpen;

  /// Goes to the virtual keyboard if open, or to the first film found.
  void _leaveDownwards() {
    if (isVirtualKeyboardOpen) {
      FocusManager.instance.primaryFocus?.focusInDirection(
        TraversalDirection.down,
      );
      return;
    }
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
              onChanged: onChanged,
              onSubmit: onSubmit,
              onCancel: onCancel,
              onVoicePressed: onVoicePressed,
              onKeyboardToggle: onKeyboardToggle,
              isVirtualKeyboardOpen: isVirtualKeyboardOpen,
            ),
          ],
        ),
      ),
    );
  }
}
