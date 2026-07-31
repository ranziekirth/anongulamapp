import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/categories.dart';
import '../data/dish_store.dart';
import '../data/image_uploader.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';

/// Admin-only form for adding another version of an existing dish.
/// Pass [variant] to edit one instead of adding a new one.
class AddVariantScreen extends StatefulWidget {
  final Dish parent;
  final DishVariant? variant;

  const AddVariantScreen({super.key, required this.parent, this.variant});

  @override
  State<AddVariantScreen> createState() => _AddVariantScreenState();
}

class _AddVariantScreenState extends State<AddVariantScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _videoController = TextEditingController();

  final _picker = ImagePicker();

  XFile? _variantImage;
  XFile? _ingredientsImage;

  String _existingVariantImagePath = '';
  String _existingIngredientsImagePath = '';

  String _priceRange = '100-300';
  bool _isSaving = false;

  bool get _isEditing => widget.variant != null;

  @override
  void initState() {
    super.initState();
    final variant = widget.variant;
    if (variant != null) {
      _nameController.text = variant.name;
      _descriptionController.text = variant.description;
      _videoController.text = variant.videoUrl;
      _existingVariantImagePath = variant.imagePath;
      _existingIngredientsImagePath = variant.ingredientsImagePath;
      _priceRange = variant.priceRange;
    } else {
      _priceRange = widget.parent.priceRange;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _videoController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool forIngredients) async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (picked == null) return;
    setState(() {
      if (forIngredients) {
        _ingredientsImage = picked;
      } else {
        _variantImage = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final imagePath = _variantImage != null
          ? await uploadDishImage(_variantImage!, 'variant')
          : _existingVariantImagePath;
      final ingredientsImagePath = _ingredientsImage != null
          ? await uploadDishImage(_ingredientsImage!, 'variant_ingredients')
          : _existingIngredientsImagePath;

      final variant = DishVariant(
        id: widget.variant?.id ??
            'variant_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        imagePath: imagePath,
        ingredientsImagePath: ingredientsImagePath,
        priceRange: _priceRange,
        videoUrl: _videoController.text.trim(),
      );

      await DishStore.saveVariant(widget.parent.id, variant);

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(
            content: Text('Could not save the variant. Please try again.')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final variantImagePath = _variantImage?.path ??
        (_existingVariantImagePath.isEmpty ? null : _existingVariantImagePath);
    final ingredientsImagePath = _ingredientsImage?.path ??
        (_existingIngredientsImagePath.isEmpty
            ? null
            : _existingIngredientsImagePath);

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(_isEditing ? 'Edit Variant' : 'Add Variant')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // ── Which dish this variant belongs to ───────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: AppTheme.primary.withOpacity(0.18)),
                ),
                child: Row(
                  children: [
                    DishThumb(dish: widget.parent, size: 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Variant of',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textLight,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.parent.name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textDark,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ── Variant photo (optional) ─────────────────────────
              _buildSectionLabel('Variant Photo (optional)'),
              const SizedBox(height: 4),
              const Text(
                "Leave empty to reuse the main dish's photo.",
                style: TextStyle(fontSize: 12, color: AppTheme.textLight),
              ),
              const SizedBox(height: 8),
              _buildImagePicker(
                imagePath: variantImagePath,
                hint: 'Tap to add a variant photo',
                onTap: () => _pickImage(false),
                onRemove: () => setState(() {
                  _variantImage = null;
                  _existingVariantImagePath = '';
                }),
              ),
              const SizedBox(height: 20),

              // ── Variant name ─────────────────────────────────────
              _buildSectionLabel('Variant Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'e.g. Adobong Puti',
                  prefixIcon:
                      Icon(Icons.auto_awesome_motion_outlined,
                          color: AppTheme.textLight),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter the variant name'
                    : null,
              ),
              const SizedBox(height: 20),

              // ── What makes it different ──────────────────────────
              _buildSectionLabel('What Makes It Different'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'e.g. Cooked without soy sauce, uses vinegar…',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please describe this variant'
                    : null,
              ),
              const SizedBox(height: 24),

              // ── Price range ──────────────────────────────────────
              _buildSectionLabel('Price Range'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: Categories.allPriceRanges.map((range) {
                  final active = _priceRange == range;
                  return ChoiceChip(
                    label: Text(Categories.label(range)),
                    selected: active,
                    onSelected: (_) => setState(() => _priceRange = range),
                    selectedColor: AppTheme.primary,
                    labelStyle: TextStyle(
                      color: active ? Colors.white : AppTheme.textMedium,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    backgroundColor: Colors.white,
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),

              // ── Ingredients image ────────────────────────────────
              _buildSectionLabel('Ingredients (optional)'),
              const SizedBox(height: 4),
              const Text(
                "Upload this variant's ingredients image. Leave empty to reuse "
                "the main dish's.",
                style: TextStyle(fontSize: 12, color: AppTheme.textLight),
              ),
              const SizedBox(height: 8),
              _buildImagePicker(
                imagePath: ingredientsImagePath,
                hint: 'Tap to add the Ingredients image',
                onTap: () => _pickImage(true),
                onRemove: () => setState(() {
                  _ingredientsImage = null;
                  _existingIngredientsImagePath = '';
                }),
                onPreview: ingredientsImagePath != null
                    ? () => FullScreenImageViewer.open(
                          context,
                          ingredientsImagePath,
                          title: 'Ingredients',
                        )
                    : null,
              ),
              const SizedBox(height: 24),

              // ── Video link ───────────────────────────────────────
              _buildSectionLabel('Video Link (optional)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _videoController,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  hintText: 'https://www.youtube.com/watch?v=…',
                  prefixIcon: Icon(Icons.play_circle_outline,
                      color: AppTheme.textLight),
                ),
              ),
              const SizedBox(height: 28),

              ElevatedButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppTheme.white,
                        ),
                      )
                    : Text(_isEditing ? 'Save Changes' : 'Add Variant'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppTheme.textDark,
      ),
    );
  }

  Widget _buildImagePicker({
    required String? imagePath,
    required String hint,
    required VoidCallback onTap,
    required VoidCallback onRemove,
    VoidCallback? onPreview,
  }) {
    if (imagePath == null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 140,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accentSoft, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_outlined,
                  size: 38, color: AppTheme.primary),
              const SizedBox(height: 8),
              Text(
                hint,
                style: const TextStyle(
                  color: AppTheme.textMedium,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Stack(
      children: [
        GestureDetector(
          onTap: onPreview ?? onTap,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: buildStoredImage(
              imagePath,
              height: 180,
              width: double.infinity,
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Row(
            children: [
              _imageActionButton(Icons.edit, onTap),
              const SizedBox(width: 8),
              _imageActionButton(Icons.close, onRemove),
            ],
          ),
        ),
      ],
    );
  }

  Widget _imageActionButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.55),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: Colors.white),
      ),
    );
  }
}
