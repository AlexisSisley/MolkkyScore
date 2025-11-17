import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart'; // Importé
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/core/theme/app_theme.dart'; // Importé pour les couleurs

class AddPlayerDialog extends ConsumerStatefulWidget {
  const AddPlayerDialog({super.key});

  @override
  ConsumerState<AddPlayerDialog> createState() => _AddPlayerDialogState();
}

class _AddPlayerDialogState extends ConsumerState<AddPlayerDialog> {
  final _nameController = TextEditingController();
  // --- MODIFIÉ ---
  File? _croppedImage; // Image recadrée pour l'UI
  File? _originalImage; // Image originale pour la sauvegarde
  // --- FIN MODIFIÉ ---
  final _picker = ImagePicker();
  final _cropper = ImageCropper(); // Ajouté
  bool _isLoading = false;
  String? _errorMessage;

  // --- MÉTHODE MODIFIÉE ---
  Future<void> _pickAndCropImage(ImageSource source) async {
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024, // Augmenté pour une meilleure qualité de recadrage
      );
      if (pickedFile == null) return;

      // 1. Lancer le recadrage
      final croppedFile = await _cropper.cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), // Carré
        compressQuality: 80,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Recadrer la photo',
            toolbarColor: AppTheme.darkTheme.primaryColor,
            toolbarWidgetColor: Colors.black,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Recadrer la photo',
            aspectRatioLockEnabled: true,
            aspectRatioPickerButtonHidden: true,
            resetAspectRatioEnabled: false,
            doneButtonTitle: 'Valider',
            cancelButtonTitle: 'Annuler',
          ),
        ],
      );

      // 2. Mettre à jour l'image si le recadrage a été fait
      if (croppedFile != null) {
        setState(() {
          // --- MODIFIÉ ---
          _originalImage = File(pickedFile.path); // Sauvegarde l'original
          _croppedImage = File(croppedFile.path); // Sauvegarde le recadré
          // --- FIN MODIFIÉ ---
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    }
  }

  // --- NOUVELLE MÉTHODE ---
  // Affiche le choix entre Caméra et Gallerie
  void _showImageSourcePicker() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickAndCropImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choisir dans la galerie'),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickAndCropImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  // --- MÉTHODE MODIFIÉE ---
  Future<void> _savePlayer() async {
    if (_nameController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Le nom ne peut pas être vide.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    await ref.read(playerProvider.notifier).addPlayer(
          _nameController.text,
          _originalImage, // Envoie l'original
          _croppedImage, // Envoie le recadré
        );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }
  // --- FIN MODIFICATION ---

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter un joueur'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _showImageSourcePicker, // MODIFIÉ
              child: CircleAvatar(
                radius: 50,
                // --- MODIFIÉ ---
                backgroundImage:
                    _croppedImage != null ? FileImage(_croppedImage!) : null,
                child: _croppedImage == null
                // --- FIN MODIFIÉ ---
                    ? const Icon(Icons.camera_alt, size: 40)
                    : null,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _nameController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nom du joueur',
                border: const OutlineInputBorder(),
                errorText: _errorMessage,
              ),
              textCapitalization: TextCapitalization.words,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Annuler'),
        ),
        _isLoading
            ? const Padding(
                padding: EdgeInsets.all(12.0),
                child: CircularProgressIndicator(),
              )
            : ElevatedButton(
                onPressed: _savePlayer,
                child: const Text('Enregistrer'),
              ),
      ],
    );
  }
}