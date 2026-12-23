import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalog.dart';
import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import '../widgets/geo_pickers.dart';
import '../data/photo_compress.dart';
import '../widgets/layout.dart';

/// Post a new item or edit one of yours.
class PostItemScreen extends StatefulWidget {
  const PostItemScreen({super.key, this.existing});

  final Item? existing;

  @override
  State<PostItemScreen> createState() => _PostItemScreenState();
}

/// A photo in the form: either already online ([url]) or just picked ([bytes]).
class _Photo {
  _Photo.url(this.url) : bytes = null, ext = '';
  _Photo.picked(Uint8List this.bytes, this.ext) : url = null;

  final String? url;
  final Uint8List? bytes;
  final String ext;

  /// Address the item card can show, for the live preview.
  late final String source = url ?? MemoryPhotos.put(bytes!);
}

class _PostItemScreenState extends State<PostItemScreen> {
  static const maxPhotos = 6;
  final _form = GlobalKey<FormState>();
  final _picker = ImagePicker();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _description = TextEditingController(text: widget.existing?.description);
  late final _wants = TextEditingController(text: widget.existing?.wants);
  late final List<_Photo> _photos = [for (final u in widget.existing?.images ?? const <String>[]) _Photo.url(u)];
  late String? _category = widget.existing?.category;
  late String? _condition = widget.existing?.condition;
  late String? _city = widget.existing?.city;
  bool _busy = false;
  bool _compressing = false;
  bool _dirty = false;
  bool _tried = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    for (final c in [_title, _description, _wants]) {
      c.addListener(() => _dirty = true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final me = context.repo.me;
    if (_city == null && me != null && me.city.isNotEmpty && me.country == context.repo.country) _city = me.city;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _wants.dispose();
    super.dispose();
  }

  Future<void> _addPhoto() async {
    final s = S.of(context);
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Row(
            children: [
              _SourceTile(
                icon: Icons.photo_camera_rounded,
                label: s.camera,
                color: AppColors.primary,
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(width: 12),
              _SourceTile(
                icon: Icons.photo_library_rounded,
                label: s.gallery,
                color: AppColors.accent,
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      // Normal photos stay as they are; only heavy ones are shrunk on the
      // phone (see PhotoCompress).
      final List<XFile> files;
      if (source == ImageSource.gallery) {
        files = await _picker.pickMultiImage(limit: maxPhotos - _photos.length);
      } else {
        final f = await _picker.pickImage(source: source);
        files = f == null ? [] : [f];
      }
      if (files.isNotEmpty) setState(() => _compressing = true);
      for (final f in files.take(maxPhotos - _photos.length)) {
        final name = f.name.toLowerCase();
        final small = await PhotoCompress.item(
          await f.readAsBytes(),
          name.contains('.') ? name.split('.').last : 'jpg',
        );
        _photos.add(_Photo.picked(Uint8List.fromList(small.bytes), small.extension));
        if (mounted) setState(() {});
      }
      if (files.isNotEmpty) setState(() => _dirty = true);
    } catch (_) {
      if (mounted) showSnack(context, s.error('unknown'));
    } finally {
      if (mounted) setState(() => _compressing = false);
    }
  }

  Future<void> _submit() async {
    final s = S.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _tried = true);
    final formOk = _form.currentState!.validate();
    String? problem;
    if (_photos.isEmpty) {
      problem = s.needPhoto;
    } else if (_category == null) {
      problem = s.chooseCategory;
    } else if (_condition == null) {
      problem = s.chooseCondition;
    } else if (_city == null) {
      problem = s.chooseCity;
    }
    if (!formOk || problem != null) {
      if (problem != null) showSnack(context, problem, icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _busy = true);
    try {
      await context.repo.saveItem(
        existing: widget.existing,
        title: _title.text,
        description: _description.text,
        category: _category!,
        condition: _condition!,
        city: _city!,
        wants: _wants.text,
        keepImages: [
          for (final p in _photos)
            if (p.url != null) p.url!,
        ],
        newPhotos: [
          for (final p in _photos)
            if (p.bytes != null) NewPhoto(p.bytes!, p.ext),
        ],
      );
      if (!mounted) return;
      if (_editing) {
        showSnack(context, s.changesSaved, icon: Icons.check_circle_rounded);
      } else {
        celebrate(context, s.published);
      }
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code), icon: Icons.error_outline_rounded);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty || _busy) return true;
    final s = S.of(context);
    return confirmDialog(context, title: s.discardTitle, body: '', confirm: s.discard, danger: true);
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    // Computers also get a live preview beside the form.
    final roomy = MediaQuery.sizeOf(context).width >= 1120;
    final side = roomy ? 32.0 : sidePad(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_editing ? s.editItem : s.newItem),
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () async {
              if (await _confirmLeave() && context.mounted) Navigator.of(context).pop();
            },
          ),
        ),
        body: Form(
          key: _form,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(side, 4, side, 30),
                  children: [
                    _Section(
                      icon: Icons.photo_library_rounded,
                      title: s.photos,
                      subtitle: s.photosHint(maxPhotos),
                      error: _tried && _photos.isEmpty,
                      child: SizedBox(
                        height: 112,
                        child: ReorderableListView.builder(
                          scrollDirection: Axis.horizontal,
                          buildDefaultDragHandles: false,
                          proxyDecorator: (child, _, _) => Material(color: Colors.transparent, child: child),
                          itemCount: _photos.length + (_photos.length < maxPhotos ? 1 : 0),
                          onReorderItem: (from, to) {
                            if (from >= _photos.length) return;
                            if (to >= _photos.length) to = _photos.length - 1;
                            setState(() {
                              _photos.insert(to, _photos.removeAt(from));
                              _dirty = true;
                            });
                          },
                          itemBuilder: (context, i) {
                            if (i == _photos.length) {
                              return Padding(
                                key: const ValueKey('add'),
                                padding: const EdgeInsetsDirectional.only(end: 10),
                                child: _AddPhotoTile(label: s.addPhoto, onTap: _addPhoto),
                              );
                            }
                            final p = _photos[i];
                            return ReorderableDelayedDragStartListener(
                              key: ObjectKey(p),
                              index: i,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(end: 10),
                                child: _PhotoTile(
                                  photo: p,
                                  category: _category ?? 'other',
                                  cover: i == 0 ? s.cover : null,
                                  onRemove: () => setState(() {
                                    _photos.remove(p);
                                    _dirty = true;
                                  }),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    _Section(
                      icon: Icons.edit_note_rounded,
                      title: s.title,
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _title,
                            maxLength: 70,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(hintText: s.titleHint, counterText: ''),
                            validator: (v) => (v ?? '').trim().length < 3 ? s.required : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _description,
                            maxLines: 4,
                            minLines: 3,
                            maxLength: 1000,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: InputDecoration(hintText: '${s.description}: ${s.descriptionHint}'),
                          ),
                        ],
                      ),
                    ),
                    _Section(
                      icon: Icons.swap_horiz_rounded,
                      title: s.wantsInReturn,
                      child: TextFormField(
                        controller: _wants,
                        maxLength: 120,
                        decoration: InputDecoration(
                          hintText: s.wantsHint,
                          counterText: '',
                          prefixIcon: const Icon(Icons.redeem_rounded, color: AppColors.primary),
                        ),
                        validator: (v) => (v ?? '').trim().length < 2 ? s.required : null,
                      ),
                    ),
                    _Section(
                      icon: Icons.category_rounded,
                      title: s.category,
                      error: _tried && _category == null,
                      child: GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 8,
                        childAspectRatio: 0.82,
                        children: [
                          for (final c in categories)
                            _CategoryOption(
                              category: c,
                              selected: _category == c.id,
                              onTap: () => setState(() {
                                _category = c.id;
                                _dirty = true;
                              }),
                            ),
                        ],
                      ),
                    ),
                    _Section(
                      icon: Icons.auto_awesome_rounded,
                      title: s.condition,
                      error: _tried && _condition == null,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final c in conditions)
                            ChoiceChip(
                              label: Text(c.label(s.ar)),
                              selected: _condition == c.id,
                              showCheckmark: false,
                              avatar: Icon(Icons.circle, size: 10, color: _condition == c.id ? Colors.white : c.color),
                              selectedColor: c.color,
                              backgroundColor: AppColors.background,
                              labelStyle: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _condition == c.id ? Colors.white : AppColors.ink,
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                              onSelected: (_) => setState(() {
                                _condition = c.id;
                                _dirty = true;
                              }),
                            ),
                        ],
                      ),
                    ),
                    _Section(
                      icon: Icons.location_on_rounded,
                      title: s.city,
                      error: _tried && _city == null,
                      child: CityField(
                        country: widget.existing?.country ?? context.repo.country,
                        initialValue: _city,
                        onChanged: (v) => setState(() {
                          _city = v;
                          _dirty = true;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              if (roomy) SizedBox(width: 340, child: _preview(s)),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          padding: EdgeInsets.fromLTRB(side, 12, side, 12 + MediaQuery.paddingOf(context).bottom),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 20, offset: const Offset(0, -4)),
            ],
          ),
          child: GradientButton(
            label: _editing ? s.saveChanges : s.publish,
            icon: _editing ? Icons.check_rounded : Icons.rocket_launch_rounded,
            loading: _busy || _compressing,
            onPressed: _compressing ? null : _submit,
          ),
        ),
      ),
    );
  }

  /// The post as others will see it, updated while typing.
  Widget _preview(S s) => ListenableBuilder(
    listenable: Listenable.merge([_title, _wants]),
    builder: (context, _) => SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(0, 4, 32, 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.preview, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          IgnorePointer(
            child: AspectRatio(
              aspectRatio: 0.66,
              child: ItemCard(
                item: Item(
                  id: 'preview',
                  ownerId: '',
                  title: _title.text.trim().isEmpty ? s.title : _title.text.trim(),
                  description: '',
                  category: _category ?? 'other',
                  condition: _condition ?? conditions.first.id,
                  city: _city ?? '',
                  wants: _wants.text.trim().isEmpty ? s.wantsInReturn : _wants.text.trim(),
                  images: [if (_photos.isNotEmpty) _photos.first.source],
                  createdAt: DateTime.now(),
                  country: context.repo.country,
                ),
                onTap: () {},
                showFavorite: false,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child, this.subtitle, this.error = false});

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget child;
  final bool error;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 14),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: error ? AppColors.danger : Colors.transparent, width: 1.4),
        boxShadow: softShadow(AppColors.primaryDark, 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, size: 18, color: AppColors.primary),
              ),
              const SizedBox(width: 10),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          if (subtitle != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 42),
              child: Text(subtitle!, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
            ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(18),
    child: Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35), width: 1.4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.add_a_photo_rounded, color: AppColors.primary, size: 30),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12.5),
          ),
        ],
      ),
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo, required this.category, required this.onRemove, this.cover});

  final _Photo photo;
  final String category;
  final VoidCallback onRemove;
  final String? cover;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 104,
    height: 104,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: photo.bytes != null
              ? Image.memory(photo.bytes!, fit: BoxFit.cover)
              : ItemPhoto(source: photo.url!, category: category),
        ),
        if (cover != null)
          PositionedDirectional(
            bottom: 6,
            start: 6,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
              child: Text(
                cover!,
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800),
              ),
            ),
          ),
        PositionedDirectional(
          top: 4,
          end: 4,
          child: GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), shape: BoxShape.circle),
              child: const Icon(Icons.close_rounded, color: Colors.white, size: 16),
            ),
          ),
        ),
      ],
    ),
  );
}

class _CategoryOption extends StatelessWidget {
  const _CategoryOption({required this.category, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = category.color;
    return Pressable(
      onTap: onTap,
      scale: 0.88,
      child: Column(
        children: [
          CategoryBubble(icon: category.icon, color: c, selected: selected, size: 54),
          const SizedBox(height: 5),
          Text(
            category.label(S.of(context).ar),
            maxLines: 2,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              height: 1.2,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? AppColors.ink : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  const _SourceTile({required this.icon, required this.label, required this.color, required this.onTap});

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Material(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 22),
          child: Column(
            children: [
              Icon(icon, color: color, size: 34),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(fontWeight: FontWeight.w800, color: color),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
