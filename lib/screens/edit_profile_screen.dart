import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../l10n/strings.dart';
import '../main.dart';
import '../models/models.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import '../widgets/geo_pickers.dart';
import '../data/photo_compress.dart';
import 'avatar_crop_screen.dart';
import '../widgets/layout.dart';

/// Change name, photo, city, bio and phone.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final Profile _me;
  late final TextEditingController _name;
  late final TextEditingController _bio;
  late final TextEditingController _phone;
  String? _city;
  NewPhoto? _avatar;
  bool _busy = false;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _me = context.repo.me!;
    _name = TextEditingController(text: _me.name);
    _bio = TextEditingController(text: _me.bio);
    _phone = TextEditingController(text: _me.phone);
    _city = _me.city.isEmpty ? null : _me.city;
  }

  @override
  void dispose() {
    _name.dispose();
    _bio.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null) return;
    final bytes = await f.readAsBytes();
    if (!mounted) return;
    // Let them fit the photo in the circle (zoom / move), then save that.
    final cropped = await Navigator.of(context)
        .push<Uint8List>(MaterialPageRoute(builder: (_) => AvatarCropScreen(bytes: bytes)));
    if (cropped == null) return;
    final small = await PhotoCompress.avatar(cropped, 'jpg');
    if (mounted) setState(() => _avatar = small);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final s = S.of(context);
    setState(() => _busy = true);
    try {
      await context.repo.updateProfile(
        name: _name.text,
        city: _city,
        bio: _bio.text,
        phone: _phone.text,
        avatar: _avatar,
      );
      if (!mounted) return;
      showSnack(context, s.profileSaved, icon: Icons.check_circle_rounded);
      Navigator.of(context).pop();
    } on AppException catch (e) {
      if (mounted) showSnack(context, s.error(e.code));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(s.editProfile)),
      body: Form(
        key: _form,
        child: ListView(
          padding: EdgeInsets.fromLTRB(sidePad(context, max: 560), 8, sidePad(context, max: 560), 30),
          children: [
            Center(
              child: GestureDetector(
                onTap: _pickAvatar,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: softShadow(AppColors.primary, 2)),
                      child: _avatar != null
                          ? ClipOval(
                              child: Image.memory(
                                Uint8List.fromList(_avatar!.bytes),
                                width: 110,
                                height: 110,
                                fit: BoxFit.cover,
                              ),
                            )
                          : Avatar(profile: _me, size: 110, ring: true),
                    ),
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: AppColors.warmGradient,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        child: const Icon(Icons.photo_camera_rounded, color: Colors.white, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: _pickAvatar,
                child: Text(s.changePhoto, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            _label(s.fullName),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.person_outline_rounded)),
              validator: (v) => (v ?? '').trim().length < 2 ? s.shortName : null,
            ),
            const SizedBox(height: 14),
            _label(s.city),
            CityField(
              country: context.settings.country,
              initialValue: _city,
              onChanged: (v) => setState(() => _city = v),
            ),
            const SizedBox(height: 14),
            _label(s.bio),
            TextFormField(
              controller: _bio,
              maxLines: 3,
              maxLength: 200,
              decoration: InputDecoration(hintText: s.bioHint),
            ),
            const SizedBox(height: 4),
            _label(s.phone),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(prefixIcon: Icon(Icons.phone_rounded), hintText: '07XXXXXXXX'),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(
          sidePad(context, max: 560),
          10,
          sidePad(context, max: 560),
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: GradientButton(label: s.saveChanges, icon: Icons.check_rounded, loading: _busy, onPressed: _save),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsetsDirectional.only(start: 4, bottom: 6),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
  );
}
