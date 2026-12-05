import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../design_system/design_system.dart';
import '../../dropdown_menu_anchor.dart';

class AppDropdownItem<T> {
  const AppDropdownItem({
    required this.value,
    required this.label,
    this.leading,
    this.enabled = true,
    this.customTextStyle,
  });

  const AppDropdownItem.header({
    required this.label,
  })  : value = null,
        leading = null,
        enabled = false,
        customTextStyle = null;

  final T? value;
  final String label;
  final Widget? leading;
  final bool enabled;
  final TextStyle? customTextStyle;
}

/// A single- or multi-select input dropdown.
///
/// Use the default constructor for single selection
/// and [AppInputOption.multiple] for multi selection.
class AppInputOption<T> extends StatefulWidget {
  /// Single-selection dropdown.
  const AppInputOption({
    super.key,
    this.items = const [],
    this.itemsLoader,
    this.knownItems = const [],
    this.value,
    this.hint,
    this.onChanged,
    this.enabled = true,
    this.maxMenuHeight = 240,
    this.leading,
    this.validator,
    this.invalidSelectionMessage = "That selection isn't allowed.",
    this.menuWidth,
    this.searchable = false,
    this.searchHint = 'Filter',
    this.filter,
  })  : multiple = false,
        values = const [],
        onValuesChanged = null,
        valuesValidator = null,
        selectedLabelBuilder = null,
        numOfItemsInLabel = null,
        closeOnSelect = true;

  /// Multi-selection dropdown. The menu stays open after each tap by
  /// default so the user can pick several items in a row; set
  /// [closeOnSelect] to `true` to close it after every tap instead.
  const AppInputOption.multiple({
    super.key,
    this.items = const [],
    this.itemsLoader,
    this.knownItems = const [],
    this.values = const [],
    this.hint,
    this.onValuesChanged,
    this.enabled = true,
    this.maxMenuHeight = 240,
    this.leading,
    this.selectedLabelBuilder,
    this.numOfItemsInLabel = 2,
    this.closeOnSelect = false,
    this.valuesValidator,
    this.invalidSelectionMessage = "That selection isn't allowed.",
    this.menuWidth,
    this.searchable = false,
    this.searchHint = 'Filter',
    this.filter,
  })  : multiple = true,
        value = null,
        onChanged = null,
        validator = null;

  final List<AppDropdownItem<T>> items;
  final String? hint;
  final bool enabled;
  final double maxMenuHeight;
  final Widget? leading;
  final bool multiple;

  // When Single-select
  final T? value;
  final ValueChanged<T?>? onChanged;

  // When Multi-select
  final List<T> values;
  final ValueChanged<List<T>>? onValuesChanged;
  final bool closeOnSelect;

  /// override for how the trigger summarizes the current
  /// selection when [multiple] is true. Defaults to a comma-separated
  /// list of labels, or "N selected" once more than [numOfItemsInLabel] are picked.
  final String Function(List<AppDropdownItem<T>> selectedItems)?
      selectedLabelBuilder;

  final int? numOfItemsInLabel;

  /// Gate for single-select. Called with the value the user just tapped,
  /// *before* it is committed. Return `true` to accept it and fire
  /// [onChanged], or `false` to reject the tap (nothing changes and
  /// [onChanged] never fires).
  final bool Function(T? candidate)? validator;

  /// Gate for multi-select. Called with what the full selection *would
  /// become* after the tapped item is added/removed, before it is
  /// committed. Return `true` to accept it and fire [onValuesChanged],
  /// or `false` to reject the tap and leave the selection as it was.
  final bool Function(List<T> candidate)? valuesValidator;

  /// Shown under the field, using the same error styling your theme
  /// already gives `InputDecoration.errorText`, whenever [validator] or
  /// [valuesValidator] rejects a tap. Pass `null` to reject silently
  /// with no visible message.
  final String? invalidSelectionMessage;

  /// Override default menu width, which is same as the trigger button
  final double? menuWidth;

  /// Loads the items lazily, the first time the menu opens.
  /// When set, [items] is ignored. The result is cached for the
  /// lifetime of the widget's State; a failed load retries on next open.
  final Future<List<AppDropdownItem<T>>> Function()? itemsLoader;

  /// Items already known (usually the current selection), used to render
  /// the trigger label before [itemsLoader] has run.
  final List<AppDropdownItem<T>> knownItems;

  /// Shows a search field at the top of the menu.
  final bool searchable;
  final String searchHint;

  /// Custom matcher. Defaults to a case-insensitive "label contains query".
  final bool Function(String query, AppDropdownItem<T> item)? filter;

  @override
  State<AppInputOption<T>> createState() => _AppInputOptionState<T>();
}

class _AppInputOptionState<T> extends State<AppInputOption<T>> {
  final _menuVisible = ValueNotifier<bool>(false);
  final _triggerKey = GlobalKey();

  final FocusNode _triggerFocusNode = FocusNode();

  final _asyncItems = ValueNotifier<AsyncSnapshot<List<AppDropdownItem<T>>>>(
    AsyncSnapshot<List<AppDropdownItem<T>>>.nothing(),
  );

  String? _error;

  @override
  void initState() {
    super.initState();
    _menuVisible.addListener(_onMenuVisibilityChanged);
  }

  @override
  void dispose() {
    _triggerFocusNode.dispose();
    _menuVisible.removeListener(_onMenuVisibilityChanged);
    _menuVisible.dispose();
    _asyncItems.dispose();
    super.dispose();
  }

  void _onMenuVisibilityChanged() {
    if (_menuVisible.value) {
      _loadItems();
    } else {
      _clearError();
    }
  }

  void _rejectSelection() {
    if (widget.invalidSelectionMessage == _error) return;
    setState(() => _error = widget.invalidSelectionMessage);
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  /// Items used to resolve labels for the trigger.
  List<AppDropdownItem<T>> get _lookupItems {
    if (widget.itemsLoader == null) return widget.items;
    return _asyncItems.value.data ?? widget.knownItems;
  }

  AppDropdownItem<T>? get _selectedItem =>
      _lookupItems.where((i) => i.value == widget.value).firstOrNull;

  List<AppDropdownItem<T>> get _selectedItems => _lookupItems
      .where((i) => i.value != null && widget.values.contains(i.value))
      .toList();

  double get _triggerWidth {
    final box = _triggerKey.currentContext?.findRenderObject() as RenderBox?;
    return box?.size.width ?? 200;
  }

  void _handleSelect(AppDropdownItem<T> item) {
    if (!widget.multiple) {
      final candidate = item.value;
      if (widget.validator != null && !widget.validator!(candidate)) {
        _rejectSelection();
        return;
      }
      _clearError();
      widget.onChanged?.call(candidate);
      _menuVisible.value = false;
      return;
    }

    final value = item.value;
    if (value == null) return;

    final updated = List<T>.from(widget.values);
    if (updated.contains(value)) {
      updated.remove(value);
    } else {
      updated.add(value);
    }

    if (widget.valuesValidator != null && !widget.valuesValidator!(updated)) {
      _rejectSelection();
      return;
    }
    _clearError();

    widget.onValuesChanged?.call(updated);

    if (widget.closeOnSelect) {
      _menuVisible.value = false;
    }
  }

  String? _triggerLabel(List<AppDropdownItem<T>> selected) {
    if (selected.isEmpty) return null;
    if (!widget.multiple) return selected.first.label;

    if (widget.selectedLabelBuilder != null) {
      return widget.selectedLabelBuilder!(selected);
    }
    if (selected.length <= widget.numOfItemsInLabel!) {
      return selected.map((e) => e.label).join(', ');
    }
    return '${selected.length} selected';
  }

  Future<void> _loadItems() async {
    final loader = widget.itemsLoader;
    if (loader == null) return;

    final current = _asyncItems.value;
    // Already loading or already loaded -> nothing to do.
    // (An error state falls through, so reopening/Retry tries again.)
    if (current.connectionState == ConnectionState.waiting || current.hasData) {
      return;
    }

    _asyncItems.value = AsyncSnapshot<List<AppDropdownItem<T>>>.waiting();
    try {
      final items = await loader();
      if (!mounted) return;
      _asyncItems.value = AsyncSnapshot.withData(ConnectionState.done, items);
    } catch (e, st) {
      if (!mounted) return;
      _asyncItems.value = AsyncSnapshot.withError(ConnectionState.done, e, st);
    }
  }

  Widget _buildMenuContent() {
    Widget menu(List<AppDropdownItem<T>> items) => _DropdownMenu<T>(
          items: items,
          multiple: widget.multiple,
          selected: widget.value,
          selectedValues: widget.multiple ? widget.values.toSet() : const {},
          onSelect: _handleSelect,
          searchable: widget.searchable,
          searchHint: widget.searchHint,
          filter: widget.filter,
        );

    if (widget.itemsLoader == null) return menu(widget.items);

    final snapshot = _asyncItems.value;
    if (snapshot.hasError) return _MenuError(onRetry: _loadItems);
    if (!snapshot.hasData) return const _MenuLoading();
    return menu(snapshot.requireData);
  }

  void _closeMenu() {
    _menuVisible.value = false;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _triggerFocusNode.requestFocus();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_menuVisible, _asyncItems]),
      builder: (context, _) {
        final isOpen = _menuVisible.value;
        final selected = widget.multiple
            ? _selectedItems
            : (_selectedItem != null
                ? [_selectedItem!]
                : <AppDropdownItem<T>>[]);

        return DropdownMenuAnchor(
          menuColor: Theme.of(context).inputDecorationTheme.fillColor,
          menuVisible: _menuVisible,
          menuWidth: widget.menuWidth ?? _triggerWidth,
          menuHeight: widget.maxMenuHeight,
          trigger: _DropdownTrigger(
            key: _triggerKey,
            focusNode: _triggerFocusNode,
            leading: widget.leading ??
                (selected.length == 1 ? selected.first.leading : null),
            label: _triggerLabel(selected),
            hint: widget.hint,
            enabled: widget.enabled,
            isOpen: isOpen,
            errorText: _error,
            onTap: widget.enabled
                ? () => _menuVisible.value
                    ? _closeMenu()
                    : _menuVisible.value = true
                : null,
          ),
          menuContent: _buildMenuContent(),
        );
      },
    );
  }
}

class _DropdownTrigger extends StatefulWidget {
  const _DropdownTrigger({
    super.key,
    this.label,
    this.hint,
    required this.isOpen,
    required this.enabled,
    this.onTap,
    this.leading,
    this.errorText,
    this.focusNode,
  });

  final String? label;
  final String? hint;
  final bool isOpen;
  final bool enabled;
  final VoidCallback? onTap;
  final Widget? leading;
  final String? errorText;
  final FocusNode? focusNode;

  @override
  State<_DropdownTrigger> createState() => _DropdownTriggerState();
}

class _DropdownTriggerState extends State<_DropdownTrigger> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FocusableActionDetector(
      focusNode: widget.focusNode,
      enabled: widget.enabled,
      mouseCursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      onFocusChange: (focused) {
        setState(() => _focused = focused);
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: widget.onTap,
        child: InputDecorator(
          isFocused: _focused || widget.isOpen,
          isEmpty: false,
          decoration: InputDecoration(
            enabled: widget.enabled,
            errorText: widget.errorText,
            errorMaxLines: 2,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (widget.leading != null) ...[
                widget.leading!,
                const SizedBox(width: AppSpacing.sm),
              ],
              Expanded(
                child: widget.label != null
                    ? Text(
                        widget.label!,
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(
                        widget.hint ?? '',
                        style: theme.inputDecorationTheme.hintStyle ??
                            theme.textTheme.bodyMedium?.copyWith(
                              color: theme.disabledColor,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
              const SizedBox(width: AppSpacing.xs),
              AnimatedRotation(
                turns: widget.isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 100),
                child: const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DropdownMenu<T> extends StatefulWidget {
  const _DropdownMenu({
    required this.items,
    required this.multiple,
    this.selected,
    this.selectedValues = const {},
    required this.onSelect,
    this.searchable = false,
    this.searchHint = 'Search',
    this.filter,
  });

  final List<AppDropdownItem<T>> items;
  final bool multiple;
  final T? selected;
  final Set<T> selectedValues;
  final ValueChanged<AppDropdownItem<T>> onSelect;
  final bool searchable;
  final String searchHint;
  final bool Function(String query, AppDropdownItem<T> item)? filter;

  @override
  State<_DropdownMenu<T>> createState() => _DropdownMenuState<T>();
}

class _DropdownMenuState<T> extends State<_DropdownMenu<T>> {
  final FocusScopeNode _focusScopeNode = FocusScopeNode();
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _query = '';

  @override
  void initState() {
    super.initState();
    if (widget.searchable) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _searchFocusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    _focusScopeNode.dispose();
    super.dispose();
  }

  bool _matches(AppDropdownItem<T> item, String query) {
    final custom = widget.filter;
    if (custom != null) return custom(query, item);
    return item.label.toLowerCase().contains(query.toLowerCase());
  }

  /// Filtered items. A header is kept only if at least one item
  /// under it matches.
  List<AppDropdownItem<T>> get _visibleItems {
    final query = _query.trim();
    if (!widget.searchable || query.isEmpty) return widget.items;

    final result = <AppDropdownItem<T>>[];
    AppDropdownItem<T>? pendingHeader;
    for (final item in widget.items) {
      final isHeader = !item.enabled && item.value == null;
      if (isHeader) {
        pendingHeader = item;
      } else if (_matches(item, query)) {
        if (pendingHeader != null) {
          result.add(pendingHeader);
          pendingHeader = null;
        }
        result.add(item);
      }
    }
    return result;
  }

  void _submitFirstMatch() {
    if (widget.multiple) return;
    final first =
        _visibleItems.where((i) => i.enabled && i.value != null).firstOrNull;
    if (first != null) widget.onSelect(first);
  }

  @override
  Widget build(BuildContext context) {
    final items = _visibleItems;
    final list = items.isEmpty
        ? const _NoResults()
        : ListView.builder(
            padding: const EdgeInsets.symmetric(
              vertical: AppSpacing.xs + AppSpacing.xs,
            ),
            shrinkWrap: true,
            itemCount: items.length,
            itemExtent: 36,
            itemBuilder: (context, index) {
              final item = items[index];

              if (!item.enabled && item.value == null) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    item.label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.grey,
                      letterSpacing: 1.2,
                    ),
                  ),
                );
              }

              final isSelected = widget.multiple
                  ? (item.value != null &&
                      widget.selectedValues.contains(item.value))
                  : item.value == widget.selected;

              return ListTile(
                dense: true,
                visualDensity: VisualDensity.compact,
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 0,
                  horizontal: AppSpacing.sm,
                ),
                selected: isSelected,
                leading: widget.multiple
                    ? _MultiSelectLeading(
                        checked: isSelected,
                        icon: item.leading,
                      )
                    : item.leading,
                title: Text(item.label, style: item.customTextStyle),
                trailing: !widget.multiple && isSelected
                    ? const Icon(Icons.check, size: 16)
                    : null,
                onTap: item.enabled ? () => widget.onSelect(item) : null,
              );
            },
          );

    return FocusScope(
      node: _focusScopeNode,
      child: widget.searchable
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SearchField(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  hint: widget.searchHint,
                  onChanged: (q) => setState(() => _query = q),
                  onSubmitted: _submitFirstMatch,
                ),
                const Divider(height: 1),
                Flexible(child: list),
              ],
            )
          : list,
    );
  }
}

class _MultiSelectLeading extends StatelessWidget {
  const _MultiSelectLeading({
    required this.checked,
    this.icon,
  });

  final bool checked;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 20,
          height: 20,
          child: IgnorePointer(
            child: Checkbox(
              value: checked,
              onChanged: (_) {},
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
        ),
        if (icon != null) ...[
          const SizedBox(width: AppSpacing.sm),
          icon!,
        ],
      ],
    );
  }
}

class _MenuLoading extends StatelessWidget {
  const _MenuLoading();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 72,
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _MenuError extends StatelessWidget {
  const _MenuError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("Couldn't load options"),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.hint,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onChanged: onChanged,
        onSubmitted: (_) => onSubmitted(),
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          prefixIcon: const Icon(Icons.search, size: 18),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
      ),
    );
  }
}

class _NoResults extends StatelessWidget {
  const _NoResults();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 72,
      child: Center(
        child: Text(
          'No results', // localize
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}
