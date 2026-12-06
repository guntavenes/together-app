import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/common.dart';
import '../../shared/application/providers.dart';
import '../../shared/domain/models.dart';

class MemoriesScreen extends ConsumerStatefulWidget {
  const MemoriesScreen({super.key});
  @override
  ConsumerState<MemoriesScreen> createState() => _MemoriesScreenState();
}

class _MemoriesScreenState extends ConsumerState<MemoriesScreen> {
  static const _istanbul = LatLng(41.0082, 28.9784);
  final _mapController = MapController();
  bool _findingLocation = false;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final value = ref.watch(memoriesProvider);
    return Scaffold(
      body: value.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => EmptyState(
          icon: Icons.map_outlined,
          title: s.t('Harita yüklenemedi', 'Could not load the map'),
          body: '$error',
        ),
        data: (all) {
          final places = all.where((memory) => memory.hasLocation).toList();
          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: places.isEmpty
                      ? _istanbul
                      : LatLng(places.first.latitude!, places.first.longitude!),
                  initialZoom: places.isEmpty ? 9.8 : 11,
                  minZoom: 8,
                  maxZoom: 12,
                  onLongPress: (_, point) => _openAddPlace(point),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.togetherapp.together',
                  ),
                  MarkerLayer(
                    markers: places
                        .map(
                          (memory) => Marker(
                            point: LatLng(memory.latitude!, memory.longitude!),
                            width: 150,
                            height: 76,
                            alignment: Alignment.topCenter,
                            child: _PlaceMarker(
                              memory: memory,
                              onTap: () => _showPlace(memory),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
                  const RichAttributionWidget(
                    attributions: [
                      TextSourceAttribution('OpenStreetMap contributors'),
                    ],
                  ),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MapHeader(
                        count: places.length,
                        s: s,
                        onAddPhoto: () =>
                            _openAddPlace(_mapController.camera.center),
                        onListTap: () => _showAllPlaces(places),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.surface.withValues(alpha: .92),
                            borderRadius: BorderRadius.circular(99),
                            boxShadow: const [
                              BoxShadow(color: Colors.black12, blurRadius: 12),
                            ],
                          ),
                          child: Text(
                            s.t(
                              'Yer eklemek için haritada basılı tut',
                              'Press and hold the map to add a place',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: 26,
                child: SafeArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'find-current-location',
                        onPressed: _findingLocation
                            ? null
                            : _moveToCurrentLocation,
                        tooltip: s.t('Konumumu bul', 'Find my location'),
                        child: _findingLocation
                            ? const Padding(
                                padding: EdgeInsets.all(10),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location_rounded),
                      ),
                      const SizedBox(height: 10),
                      FloatingActionButton.extended(
                        heroTag: 'mark-map-center',
                        onPressed: () =>
                            _openAddPlace(_mapController.camera.center),
                        icon: const Icon(Icons.add_location_alt_rounded),
                        label: Text(s.t('Burayı işaretle', 'Mark this place')),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _moveToCurrentLocation() async {
    final s = AppStrings.of(context);
    setState(() => _findingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('location_services_disabled');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('location_permission_denied');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 7),
        ),
      );
      final point = LatLng(position.latitude, position.longitude);
      _mapController.move(point, 12);
    } catch (error) {
      if (!mounted) return;
      setState(() => _findingLocation = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.t(
              'GPS konumu alınamadı. Haritayı sürükleyip istediğin yeri işaretleyebilirsin.',
              'GPS location was unavailable. Move the map and mark any place.',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _findingLocation = false);
    }
  }

  Future<void> _openAddPlace(LatLng point) async {
    final s = AppStrings.of(context);
    final place = TextEditingController();
    final tag = TextEditingController();
    final note = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var rating = 8.0;
    var saving = false;
    Uint8List? photoBytes;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            22,
            4,
            22,
            MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_rounded,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          s.t('Buraya bir anı bırak', 'Leave a memory here'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  InkWell(
                    onTap: saving
                        ? null
                        : () async {
                            final photo = await ImagePicker().pickImage(
                              source: ImageSource.gallery,
                              maxWidth: 2000,
                              imageQuality: 82,
                            );
                            if (photo == null) return;
                            final bytes = await photo.readAsBytes();
                            setSheetState(() => photoBytes = bytes);
                          },
                    borderRadius: BorderRadius.circular(22),
                    child: Ink(
                      height: 150,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(22),
                        image: photoBytes == null
                            ? null
                            : DecorationImage(
                                image: MemoryImage(photoBytes!),
                                fit: BoxFit.cover,
                              ),
                      ),
                      child: photoBytes == null
                          ? Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.add_photo_alternate_outlined,
                                  size: 36,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.t(
                                    'Ortak anınıza fotoğraf ekleyin',
                                    'Add a photo to your shared memory',
                                  ),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            )
                          : Align(
                              alignment: Alignment.topRight,
                              child: Padding(
                                padding: const EdgeInsets.all(9),
                                child: IconButton.filled(
                                  onPressed: () =>
                                      setSheetState(() => photoBytes = null),
                                  icon: const Icon(Icons.close_rounded),
                                ),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: place,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: s.t('Yer veya aktivite', 'Place or activity'),
                      hintText: s.t('Örn. X Restoran', 'e.g. X Restaurant'),
                    ),
                    validator: (value) => (value?.trim().length ?? 0) < 2
                        ? s.t(
                            'Bir yer veya aktivite yaz',
                            'Enter a place or activity',
                          )
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: tag,
                    maxLength: 60,
                    decoration: InputDecoration(
                      labelText: s.t('Kısa etiket', 'Short label'),
                      hintText: s.t(
                        'Örn. Yıldönümü yemeği',
                        'e.g. Anniversary dinner',
                      ),
                    ),
                    validator: (value) => (value?.trim().length ?? 0) < 2
                        ? s.t(
                            'Birkaç kelimeyle anlat',
                            'Describe it in a few words',
                          )
                        : null,
                  ),
                  Row(
                    children: [
                      Text(
                        s.t('Puan', 'Rating'),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const Spacer(),
                      _RatingBadge(rating: rating.round()),
                    ],
                  ),
                  Slider(
                    value: rating,
                    min: 1,
                    max: 10,
                    divisions: 9,
                    onChanged: (value) => setSheetState(() => rating = value),
                  ),
                  TextFormField(
                    controller: note,
                    minLines: 2,
                    maxLines: 4,
                    maxLength: 1000,
                    decoration: InputDecoration(
                      labelText: s.t('Not (isteğe bağlı)', 'Note (optional)'),
                      hintText: s.t(
                        'Yemekleri çok iyi, manzarası harikaydı…',
                        'Great food, beautiful view…',
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            setSheetState(() => saving = true);
                            try {
                              await ref
                                  .read(repositoryProvider)
                                  .addMemory(
                                    Memory(
                                      id: DateTime.now().toIso8601String(),
                                      title: place.text.trim(),
                                      placeName: place.text.trim(),
                                      tag: tag.text.trim(),
                                      description: note.text.trim(),
                                      rating: rating.round(),
                                      latitude: point.latitude,
                                      longitude: point.longitude,
                                      date: DateTime.now(),
                                      photoBytes: photoBytes,
                                    ),
                                  );
                              ref.invalidate(memoriesProvider);
                              if (sheetContext.mounted) {
                                Navigator.pop(sheetContext);
                              }
                            } catch (error) {
                              if (!sheetContext.mounted) return;
                              setSheetState(() => saving = false);
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    s.t(
                                      'Yer kaydedilemedi: $error',
                                      'Could not save the place: $error',
                                    ),
                                  ),
                                ),
                              );
                            }
                          },
                    icon: saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.add_location_alt_rounded),
                    label: Text(s.t('Haritada işaretle', 'Mark on map')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // The modal keeps animating after its Future completes. Releasing the
    // controllers before the route is fully gone breaks focus and keyboard.
    await Future<void>.delayed(const Duration(milliseconds: 400));
    place.dispose();
    tag.dispose();
    note.dispose();
  }

  void _showPlace(Memory memory) {
    final s = AppStrings.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (memory.photoUrl != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Image.network(
                    memory.photoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.broken_image_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
            ],
            Row(
              children: [
                Expanded(
                  child: Text(
                    memory.placeName ?? memory.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                _RatingBadge(rating: memory.rating ?? 0),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              memory.tag ?? memory.title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (memory.description.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                memory.description,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(height: 1.45),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 17),
                const SizedBox(width: 7),
                Text(DateFormat.yMMMMd(s.tr ? 'tr' : 'en').format(memory.date)),
                const Spacer(),
                Icon(
                  memory.votedByMe
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 19,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 5),
                Text('${memory.voteCount}'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showAllPlaces(List<Memory> places) {
    final s = AppStrings.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .55,
          child: places.isEmpty
              ? EmptyState(
                  icon: Icons.add_location_alt_outlined,
                  title: s.t('Henüz işaret yok', 'No places yet'),
                  body: s.t(
                    'Haritada basılı tutarak ilk yerinizi ekleyin.',
                    'Press and hold the map to add your first place.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                  itemCount: places.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final memory = places[index];
                    return ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.place_outlined),
                      ),
                      title: Text(memory.placeName ?? memory.title),
                      subtitle: Text(memory.tag ?? ''),
                      trailing: _RatingBadge(rating: memory.rating ?? 0),
                      onTap: () {
                        Navigator.pop(context);
                        _mapController.move(
                          LatLng(memory.latitude!, memory.longitude!),
                          15,
                        );
                        _showPlace(memory);
                      },
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _MapHeader extends StatelessWidget {
  const _MapHeader({
    required this.count,
    required this.s,
    required this.onAddPhoto,
    required this.onListTap,
  });
  final int count;
  final AppStrings s;
  final VoidCallback onAddPhoto;
  final VoidCallback onListTap;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surface.withValues(alpha: .96),
    borderRadius: BorderRadius.circular(24),
    elevation: 3,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 13, 10, 13),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF9DB3), Color(0xFF8F2949)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.map_rounded, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.t('Bizim haritamız', 'Our map'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                Text(
                  s.t('$count ortak yer', '$count shared places'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: onAddPhoto,
            tooltip: s.t('Fotoğraflı anı ekle', 'Add a photo memory'),
            icon: const Icon(Icons.add_a_photo_rounded),
          ),
          IconButton(
            onPressed: onListTap,
            tooltip: s.t('Listeyi aç', 'Open list'),
            icon: const Icon(Icons.view_list_rounded),
          ),
        ],
      ),
    ),
  );
}

class _PlaceMarker extends StatelessWidget {
  const _PlaceMarker({required this.memory, required this.onTap});
  final Memory memory;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 140),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xFF731C38),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            memory.tag ?? memory.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const Icon(
          Icons.location_on_rounded,
          color: Color(0xFF731C38),
          size: 31,
        ),
      ],
    ),
  );
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});
  final int rating;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.star_rounded, size: 17, color: Color(0xFF8F2949)),
        const SizedBox(width: 4),
        Text('$rating/10', style: const TextStyle(fontWeight: FontWeight.w800)),
      ],
    ),
  );
}
