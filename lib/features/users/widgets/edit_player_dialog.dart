import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:molkky_score/core/providers/player_provider.dart';
import 'package:molkky_score/core/theme/app_theme.dart';
import 'package:molkky_score/models/player.dart';
// --- IMPORT SUPPRIMÉ ---
// import 'package:molkky_score/features/users/widgets/player_stats_dialog.dart';
// --- FIN SUPPRESSION ---

class EditPlayerDialog extends ConsumerStatefulWidget {
  final Player player;
  const EditPlayerDialog({super.key, required this.player});

  @override
  ConsumerState<EditPlayerDialog> createState() => _EditPlayerDialogState();
}

class _EditPlayerDialogState extends ConsumerState<EditPlayerDialog> {
  late final TextEditingController _nameController;
  File? _croppedImage; 
  File? _originalImage; 
  bool _imageRemoved = false; 
  final _picker = ImagePicker();
  final _cropper = ImageCropper();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.player.name);
    if (widget.player.imagePath != null) {
      _croppedImage = File(widget.player.imagePath!);
    }
  }

  Future<void> _pickAndCropImage(ImageSource source) async {
    // ... (méthode inchangée)
    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
      );
      if (pickedFile == null) return;

      final croppedFile = await _cropper.cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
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

      if (croppedFile != null) {
        setState(() {
          _originalImage = File(pickedFile.path); 
          _croppedImage = File(croppedFile.path); 
          _imageRemoved = false; 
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

  Future<void> _recropImage() async {
    // ... (méthode inchangée)
    String? sourcePath = widget.player.originalImagePath;
    if (sourcePath == null) {
      sourcePath = _croppedImage?.path;
    }
    if (sourcePath == null) return;

    try {
      final croppedFile = await _cropper.cropImage(
        sourcePath: sourcePath, 
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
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

      if (croppedFile != null) {
        setState(() {
          _croppedImage = File(croppedFile.path); 
          _originalImage = null; 
          _imageRemoved = false; 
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

  void _showImageSourcePicker() {
    // ... (méthode inchangée)
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Prendre une nouvelle photo'),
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
            if (_croppedImage != null)
              ListTile(
                leading: const Icon(Icons.crop), 
                title: const Text('Recadrer la photo actuelle'),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _recropImage(); 
                },
              ),
            if (_croppedImage != null)
              ListTile(
                leading: Icon(Icons.delete, color: Theme.of(context).colorScheme.error),
                title: Text('Supprimer la photo', style: TextStyle(color: Theme.of(context).colorScheme.error)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  setState(() {
                    _croppedImage = null;
                    _originalImage = null;
                    _imageRemoved = true;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _updatePlayer() async {
    // ... (méthode inchangée)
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

    File? finalCroppedFile;
    if (_croppedImage != null && _croppedImage!.path != widget.player.imagePath) {
      finalCroppedFile = _croppedImage;
    }

    await ref.read(playerProvider.notifier).editPlayer(
          id: widget.player.id,
          newName: _nameController.text,
          newOriginalFile: _originalImage,
          newCroppedFile: finalCroppedFile,
          removeImage: _imageRemoved,
        );

    if (mounted) {
      Navigator.of(context).pop(); // Ferme le dialogue
    }
  }

  void _confirmDeletePlayer() {
    // ... (méthode inchangée)
    showDialog(
      context: context, 
      builder: (ctx) => AlertDialog( 
        title: const Text('Confirmation'),
        content: Text('Voulez-vous vraiment supprimer ${widget.player.name} ?'),
        actions: [
          TextButton(
            child: const Text('Annuler'),
            onPressed: () => Navigator.of(ctx).pop(), 
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Supprimer'),
            onPressed: () {
              ref.read(playerProvider.notifier).deletePlayer(widget.player.id);
              Navigator.of(ctx).pop(); // Ferme confirmation
              Navigator.of(context).pop(); // Ferme edit_dialog
            },
          ),
        ],
      ),
    );
  }
  
  // --- MÉTHODE SUPPRIMÉE ---
  /*
  void _showStats() {
    showDialog(
      context: context,
      builder: (ctx) => PlayerStatsDialog(player: widget.player),
    );
  }
  */
  // --- FIN SUPPRESSION ---


  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      // --- MODIFIÉ ICI (TITRE) ---
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text('Modifier le joueur'),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Bouton Stats (SUPPRIMÉ)
              // Bouton Supprimer
              IconButton(
                icon: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.error),
                onPressed: _confirmDeletePlayer,
                tooltip: 'Supprimer ce joueur',
              ),
            ],
          ),
        ],
      ),
      // --- FIN MODIFICATION TITRE ---
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            GestureDetector(
              onTap: _showImageSourcePicker,
              child: Stack( 
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundImage:
                        _croppedImage != null ? FileImage(_croppedImage!) : null,
                    child: _croppedImage == null
                        ? const Icon(Icons.person, size: 40) 
                        : null,
                  ),
                  Container(
                    height: 100,
                    width: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withOpacity(0.4),
                    ),
                  ),
                  const Text(
                    'Modifier\nla photo',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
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
        ElevatedButton( 
          onPressed: () => Navigator.of(context).pop(),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
          ),
          child: const Text('Annuler'),
        ),
        
        const Spacer(),

        _isLoading
            ? Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: const SizedBox(
                  height: 20, 
                  width: 20, 
                  child: CircularProgressIndicator(strokeWidth: 3),
                ),
              )
            : ElevatedButton(
                onPressed: _updatePlayer,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                ),
                child: const Text('Enregistrer'),
              ),
      ],
    );
  }
}