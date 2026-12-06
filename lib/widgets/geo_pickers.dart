import 'package:material_ui/material_ui.dart';

import '../data/geo.dart';
import '../l10n/strings.dart';
import '../theme.dart';

/// Full-height sheet listing every country with its flag and a search box.
Future<Country?> showCountryPicker(BuildContext context, {String? selected}) => showModalBottomSheet<Country>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: false,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
  builder: (_) => _CountrySheet(selected: selected),
);

/// Sheet listing the main regions of [country] (governorates, states…),
/// biggest first, with a search box. Returns the region id.
Future<String?> showCityPicker(BuildContext context, {required String country, String? selected}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (_) => _CitySheet(country: country, selected: selected),
    );

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.hint, required this.onQuery, required this.child});

  final String title;
  final String hint;
  final ValueChanged<String> onQuery;
  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.86,
    child: Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 44,
          height: 5,
          decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(5)),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 12, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
              ),
              IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close_rounded)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: TextField(
            autofocus: false,
            onChanged: onQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon: const Icon(Icons.search_rounded),
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
            ),
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet({this.selected});

  final String? selected;

  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final q = _q.trim().toLowerCase();
    final list = [
      for (final c in Geo.countries)
        if (q.isEmpty || c.en.toLowerCase().contains(q) || c.ar.contains(q) || c.code.toLowerCase() == q) c,
    ]..sort((a, b) => a.label(s.ar).compareTo(b.label(s.ar)));
    // The current country first, so it's easy to confirm.
    final sel = widget.selected == null ? null : Geo.country(widget.selected!);
    if (sel != null && list.remove(sel)) list.insert(0, sel);
    return _SheetFrame(
      title: s.chooseCountry,
      hint: s.searchCountry,
      onQuery: (v) => setState(() => _q = v),
      child: list.isEmpty
          ? _Empty(text: s.noMatches)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final c = list[i];
                final on = c.code == widget.selected;
                return _Row(
                  leading: Text(c.flag, style: const TextStyle(fontSize: 26)),
                  title: c.label(s.ar),
                  subtitle: s.ar ? c.en : null,
                  selected: on,
                  onTap: () => Navigator.of(context).pop(c),
                );
              },
            ),
    );
  }
}

class _CitySheet extends StatefulWidget {
  const _CitySheet({required this.country, this.selected});

  final String country;
  final String? selected;

  @override
  State<_CitySheet> createState() => _CitySheetState();
}

class _CitySheetState extends State<_CitySheet> {
  String _q = '';
  List<GeoCity>? _all;

  @override
  void initState() {
    super.initState();
    Geo.cities(widget.country).then((v) {
      if (mounted) setState(() => _all = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final all = _all;
    final q = _q.trim().toLowerCase();
    final list = all == null
        ? const <GeoCity>[]
        : [
            for (final c in all)
              if (c.matches(q)) c,
          ];
    final country = Geo.country(widget.country);
    return _SheetFrame(
      title: '${country?.flag ?? ''}  ${s.chooseCity}',
      hint: s.searchCity,
      onQuery: (v) => setState(() => _q = v),
      child: all == null
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
              itemCount: list.isEmpty ? 1 : list.length,
              itemBuilder: (context, i) {
                if (list.isEmpty) return _Empty(text: s.noMatches);
                final c = list[i];
                final label = c.label(s.ar);
                final sub = [if (label != c.en) c.en, if (c.state.isNotEmpty && c.state != c.en) c.state].join(' · ');
                return _Row(
                  leading: const Icon(Icons.location_on_rounded, color: AppColors.primaryLight),
                  title: label,
                  subtitle: sub.isEmpty ? null : sub,
                  selected: c.id == Geo.normalize(widget.selected ?? ''),
                  onTap: () => Navigator.of(context).pop(c.id),
                );
              },
            ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.leading, required this.title, this.subtitle, this.selected = false, required this.onTap});

  final Widget leading;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Material(
      color: selected ? AppColors.mint : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              SizedBox(width: 34, child: Center(child: leading)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: selected ? AppColors.primary : AppColors.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.muted),
                      ),
                  ],
                ),
              ),
              if (selected) const Icon(Icons.check_circle_rounded, color: AppColors.primary),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(40),
    child: Column(
      children: [
        const Icon(Icons.travel_explore_rounded, size: 44, color: AppColors.navIdle),
        const SizedBox(height: 10),
        Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
      ],
    ),
  );
}

/// Form field that opens the city picker. Holds a city id or a typed name.
class CityField extends FormField<String> {
  CityField({
    super.key,
    required String country,
    String? initialValue,
    required ValueChanged<String> onChanged,
    super.validator,
    String? hint,
  }) : super(
         initialValue: initialValue == null || initialValue.isEmpty ? null : Geo.normalize(initialValue),
         builder: (state) {
           final context = state.context;
           final s = S.of(context);
           final value = state.value;
           final label = value == null || value.isEmpty ? null : Geo.cityLabel(value, s.ar);
           return InkWell(
             borderRadius: BorderRadius.circular(16),
             onTap: () async {
               final picked = await showCityPicker(context, country: country, selected: value);
               if (picked == null) return;
               state.didChange(picked);
               onChanged(picked);
             },
             child: InputDecorator(
               isEmpty: label == null || label.isEmpty,
               decoration: InputDecoration(
                 prefixIcon: const Icon(Icons.location_city_rounded),
                 suffixIcon: const Icon(Icons.unfold_more_rounded),
                 hintText: hint ?? s.chooseCity,
                 errorText: state.errorText,
               ),
               child: Text(
                 label ?? '',
                 maxLines: 1,
                 overflow: TextOverflow.ellipsis,
                 style: const TextStyle(fontSize: 15),
               ),
             ),
           );
         },
       );
}

/// Small flag + country name pill that opens the country picker.
class CountryButton extends StatelessWidget {
  const CountryButton({
    super.key,
    required this.code,
    required this.onChanged,
    this.dark = false,
    this.compact = false,
  });

  final String code;
  final ValueChanged<Country> onChanged;

  /// White text for use on the purple header.
  final bool dark;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final c = Geo.country(code);
    final fg = dark ? Colors.white : AppColors.ink;
    return Material(
      color: dark ? Colors.white.withValues(alpha: 0.16) : AppColors.mint,
      borderRadius: BorderRadius.circular(30),
      child: InkWell(
        borderRadius: BorderRadius.circular(30),
        onTap: () async {
          final picked = await showCountryPicker(context, selected: code);
          if (picked != null) onChanged(picked);
        },
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 14, vertical: compact ? 6 : 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(c?.flag ?? '🌍', style: TextStyle(fontSize: compact ? 16 : 20)),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  c?.label(s.ar) ?? code,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: compact ? 12.5 : 14),
                ),
              ),
              const SizedBox(width: 3),
              Icon(Icons.keyboard_arrow_down_rounded, color: fg, size: compact ? 18 : 20),
            ],
          ),
        ),
      ),
    );
  }
}
