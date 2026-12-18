import 'package:app_stayly/core/theme/app_colors.dart';
import 'package:app_stayly/core/theme/app_tokens.dart';
import 'package:app_stayly/core/theme/app_typography.dart';
import 'package:app_stayly/models/booking/booking_model.dart'
    show formatChildAgeLabel;
import 'package:app_stayly/widgets/common/stayly_app_bar.dart';
import 'package:flutter/material.dart';

typedef GuestSelection = ({int adults, int children, int pets});

const GuestSelection defaultGuestSelection = (adults: 1, children: 0, pets: 0);

@immutable
class SearchOccupancySelection {
  const SearchOccupancySelection({
    this.rooms = 1,
    this.adults = 1,
    this.children = 0,
    this.childrenAges = const [],
    this.pets = 0,
  });

  final int rooms;
  final int adults;
  final int children;
  final List<int> childrenAges;
  final int pets;

  int get totalGuests => adults + children;

  GuestSelection toGuestSelection() =>
      (adults: adults, children: children, pets: pets);

  factory SearchOccupancySelection.fromGuestSelection(
    GuestSelection guests, {
    int rooms = 1,
    List<int> childrenAges = const [],
  }) {
    final safeChildren = guests.children.clamp(0, 10);
    final normalizedAges = List<int>.generate(
      safeChildren,
      (i) => i < childrenAges.length ? childrenAges[i].clamp(0, 17) : 6,
      growable: false,
    );
    return SearchOccupancySelection(
      rooms: rooms.clamp(1, 10),
      adults: guests.adults.clamp(1, 20),
      children: safeChildren,
      childrenAges: normalizedAges,
      pets: guests.pets.clamp(0, 5),
    );
  }

  SearchOccupancySelection copyWith({
    int? rooms,
    int? adults,
    int? children,
    List<int>? childrenAges,
    int? pets,
  }) {
    return SearchOccupancySelection(
      rooms: rooms ?? this.rooms,
      adults: adults ?? this.adults,
      children: children ?? this.children,
      childrenAges: childrenAges ?? this.childrenAges,
      pets: pets ?? this.pets,
    );
  }
}

String formatGuestSummary(GuestSelection guests) => [
  '${guests.adults} người lớn',
  '${guests.children} trẻ em',
  if (guests.pets > 0) '${guests.pets} thú cưng',
].join(' · ');

String formatOccupancySummary(SearchOccupancySelection selection) => [
  if (selection.rooms > 1) '${selection.rooms} phòng',
  '${selection.adults} người lớn',
  '${selection.children} trẻ em',
  if (selection.pets > 0) '${selection.pets} thú cưng',
].join(' · ');

Future<SearchOccupancySelection?> openSearchOccupancyPicker(
  BuildContext context, {
  required SearchOccupancySelection initial,
}) {
  return Navigator.of(
    context,
    rootNavigator: true,
  ).push<SearchOccupancySelection>(
    MaterialPageRoute<SearchOccupancySelection>(
      builder: (_) => SearchGuestPickerScreen(initial: initial),
    ),
  );
}

class SearchGuestPickerScreen extends StatefulWidget {
  const SearchGuestPickerScreen({super.key, required this.initial});

  final SearchOccupancySelection initial;

  @override
  State<SearchGuestPickerScreen> createState() =>
      _SearchGuestPickerScreenState();
}

class _SearchGuestPickerScreenState extends State<SearchGuestPickerScreen> {
  static const int _defaultChildAge = 6;

  late int _rooms;
  late int _adults;
  late int _pets;
  late List<int> _childrenAges;

  @override
  void initState() {
    super.initState();
    _rooms = widget.initial.rooms.clamp(1, 10);
    _adults = widget.initial.adults.clamp(1, 20);
    _pets = widget.initial.pets.clamp(0, 5);
    final childCount = widget.initial.children.clamp(0, 10);
    _childrenAges = List<int>.generate(
      childCount,
      (i) => i < widget.initial.childrenAges.length
          ? widget.initial.childrenAges[i].clamp(0, 17)
          : _defaultChildAge,
    );
  }

  void _setChildrenCount(int nextCount) {
    final safe = nextCount.clamp(0, 10);
    setState(() {
      if (safe > _childrenAges.length) {
        while (_childrenAges.length < safe) {
          _childrenAges.add(_defaultChildAge);
        }
      } else if (safe < _childrenAges.length) {
        _childrenAges = _childrenAges.sublist(0, safe);
      }
    });
  }

  Future<void> _pickChildAge(int index) async {
    final currentAge = _childrenAges[index];
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Text(
                'Độ tuổi trẻ em thứ ${index + 1}',
                style: AppTypography.heading3,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Flexible(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: 18,
                itemBuilder: (_, age) {
                  final isSelected = age == currentAge;
                  return ListTile(
                    title: Text(
                      formatChildAgeLabel(age),
                      style: AppTypography.body.copyWith(
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(
                            Icons.check_rounded,
                            color: AppColors.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(sheetContext).pop(age),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) {
      setState(() => _childrenAges[index] = picked);
    }
  }

  void _reset() {
    setState(() {
      _rooms = 1;
      _adults = 1;
      _pets = 0;
      _childrenAges = [];
    });
  }

  void _confirm() {
    Navigator.of(context).pop(
      SearchOccupancySelection(
        rooms: _rooms,
        adults: _adults,
        children: _childrenAges.length,
        childrenAges: List<int>.unmodifiable(_childrenAges),
        pets: _pets,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalGuests = _adults + _childrenAges.length;
    final hasCustom =
        _rooms > 1 || _adults > 1 || _childrenAges.isNotEmpty || _pets > 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StaylyAppBar(
        title: 'Chọn phòng & khách',
        actions: [
          if (hasCustom)
            TextButton(onPressed: _reset, child: const Text('Đặt lại')),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.lgAll,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      _CounterRow(
                        label: 'Phòng',
                        hint: 'Số phòng mong muốn khi lưu trú',
                        value: _rooms,
                        min: 1,
                        max: 10,
                        onChanged: (v) => setState(() => _rooms = v),
                      ),
                      const Divider(color: AppColors.border),
                      _CounterRow(
                        label: 'Người lớn',
                        hint: 'Từ 18 tuổi trở lên',
                        value: _adults,
                        min: 1,
                        max: 20,
                        onChanged: (v) => setState(() => _adults = v),
                      ),
                      const Divider(color: AppColors.border),
                      _CounterRow(
                        label: 'Trẻ em',
                        hint: 'Từ 0 – 17 tuổi',
                        value: _childrenAges.length,
                        min: 0,
                        max: 10,
                        onChanged: _setChildrenCount,
                      ),
                      const Divider(color: AppColors.border),
                      _CounterRow(
                        label: 'Thú cưng',
                        hint: 'Chỉ hiện chỗ ở cho phép thú cưng',
                        value: _pets,
                        min: 0,
                        max: 5,
                        onChanged: (v) => setState(() => _pets = v),
                      ),
                    ],
                  ),
                ),
                if (_childrenAges.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Độ tuổi của trẻ em',
                    style: AppTypography.cardTitle.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Chọn độ tuổi chính xác cho từng trẻ (0–17 tuổi) để ước tính sức chứa và phụ thu chính xác hơn.',
                    style: AppTypography.caption,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Material(
                    color: AppColors.surface,
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.lgAll,
                      side: BorderSide(color: AppColors.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < _childrenAges.length; i++) ...[
                          if (i > 0)
                            const Divider(height: 1, color: AppColors.border),
                          ListTile(
                            key: ValueKey('child_age_row_$i'),
                            title: Text(
                              'Trẻ em ${i + 1}',
                              style: AppTypography.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.sm,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                borderRadius: AppRadius.pillAll,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatChildAgeLabel(_childrenAges[i]),
                                    style: AppTypography.caption.copyWith(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ),
                            ),
                            onTap: () => _pickChildAge(i),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
              boxShadow: AppShadows.stickyBar,
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.sm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$_rooms phòng · $totalGuests khách${_pets > 0 ? ' · $_pets thú cưng' : ''}',
                      style: AppTypography.body.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSizes.buttonHeight,
                          ),
                        ),
                        onPressed: _confirm,
                        child: const Text('Xác nhận'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CounterRow extends StatelessWidget {
  const _CounterRow({
    required this.label,
    required this.hint,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String hint;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTypography.body.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(hint, style: AppTypography.caption),
              ],
            ),
          ),
          IconButton.outlined(
            tooltip: 'Giảm $label',
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: AppTypography.body.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          IconButton.outlined(
            tooltip: 'Tăng $label',
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
