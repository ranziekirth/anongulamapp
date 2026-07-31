import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../data/categories.dart';
import '../data/dish_store.dart';
import '../data/image_uploader.dart';
import '../models/dish_model.dart';
import '../theme/app_theme.dart';
import '../widgets/dish_image.dart';

/// Admin-only form for adding a new dish to the app.
/// Pass [dish] to edit an existing dish instead of adding a new one.
class AddDishScreen extends StatefulWidget {
  final Dish? dish;

  const AddDishScreen({super.key, this.dish});

  @override
  State<AddDishScreen> createState() => _AddDishScreenState();
}

class _AddDishScreenState extends State<AddDishScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _videoController = TextEditingController();

  final _picker = ImagePicker();

  XFile? _dishImage;
  XFile? _ingredientsImage;

  // Paths of images already saved on the dish being edited. Kept unless the
  // admin picks a replacement or removes them.
  String _existingDishImagePath = '';
  String _existingIngredientsImagePath = '';

  final Set<String> _selectedIngredients = {};
  final Set<String> _selectedDishTypes = {};
  final Set<String> _selectedFlavors = {};
  String _priceRange = '100-300';

  bool _isSaving = false;

  bool get _isEditing => widget.dish != null;

  @override
  void initState() {
    super.initState();
    final dish = widget.dish;
    if (dish != null) {
      _nameController.text = dish.name;
      _descriptionController.text = dish.description;
      _videoController.text = dish.videoUrl;
      _existingDishImagePath = dish.imagePath;
      _existingIngredientsImagePath = dish.ingredientsImagePath;
      _selectedIngredients.addAll(dish.mainIngredients);
      _selectedDishTypes.addAll(dish.dishTypes);
      _selectedFlavors.addAll(dish.flavors);
      _priceRange = dish.priceRange;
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
        _dishImage = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    // An untagged category can never match a preference, so the dish would be
    // invisible to anyone searching by it. Better to catch that here than to
    // wonder later why a dish never shows up.
    final missing = <String>[
      if (_selectedIngredients.isEmpty) 'main ingredient',
      if (_selectedDishTypes.isEmpty) 'cooking style',
      if (_selectedFlavors.isEmpty) 'flavor',
    ];
    if (missing.isNotEmpty) {
      _showMessage('Please select at least one ${missing.first}.');
      return;
    }

    // Dishes saved before the cap existed can arrive here over the limit —
    // the chips only stop you adding more, they can't un-save history.
    final overCap = <String>[
      if (_selectedIngredients.length > Categories.maxTagsPerCategory)
        'main ingredients',
      if (_selectedDishTypes.length > Categories.maxTagsPerCategory)
        'cooking styles',
      if (_selectedFlavors.length > Categories.maxTagsPerCategory) 'flavors',
    ];
    if (overCap.isNotEmpty) {
      _showMessage('Please keep ${overCap.first} to '
          '${Categories.maxTagsPerCategory} or fewer.');
      return;
    }

    if (_ingredientsImage == null && _existingIngredientsImagePath.isEmpty) {
      _showMessage('Please add the Ingredients image.');
      return;
    }

    setState(() => _isSaving = true);
    try {
      final dishImagePath = _dishImage != null
          ? await uploadDishImage(_dishImage!, 'dish')
          : _existingDishImagePath;
      final ingredientsImagePath = _ingredientsImage != null
          ? await uploadDishImage(_ingredientsImage!, 'ingredients')
          : _existingIngredientsImagePath;

      final dish = Dish(
        id: widget.dish?.id ??
            'admin_${DateTime.now().millisecondsSinceEpoch}',
        name: _nameController.text.trim(),
        description: _descriptionController.text.trim(),
        imagePath: dishImagePath,
        ingredientsImagePath: ingredientsImagePath,
        // Canonical spelling and fixed order, so what we write matches what
        // the matcher expects without relying on the load-time repair.
        mainIngredients:
            Categories.normalizeIngredients(_selectedIngredients),
        dishTypes: Categories.normalizeDishTypes(_selectedDishTypes),
        flavors: Categories.normalizeFlavors(_selectedFlavors),
        priceRange: Categories.normalizePriceRange(_priceRange),
        videoUrl: _videoController.text.trim(),
        // Variants are managed on their own screen — keep the saved ones.
        variants: widget.dish?.variants ?? const [],
      );

      if (_isEditing) {
        await DishStore.updateDish(dish);
      } else {
        await DishStore.addDish(dish);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      _showMessage('Could not save the dish. Please try again.');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final dishImagePath = _dishImage?.path ??
        (_existingDishImagePath.isEmpty ? null : _existingDishImagePath);
    final ingredientsImagePath = _ingredientsImage?.path ??
        (_existingIngredientsImagePath.isEmpty
            ? null
            : _existingIngredientsImagePath);

    return Scaffold(
      backgroundColor: AppTheme.primaryPale,
      appBar: AppBar(title: Text(_isEditing ? 'Edit Dish' : 'Add Dish')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              // ── Dish image (optional) ────────────────────────────
              _buildSectionLabel('Dish Image (optional)'),
              const SizedBox(height: 8),
              _buildImagePicker(
                imagePath: dishImagePath,
                hint: 'Tap to add a dish photo',
                onTap: () => _pickImage(false),
                onRemove: () => setState(() {
                  _dishImage = null;
                  _existingDishImagePath = '';
                }),
              ),
              const SizedBox(height: 20),

              // ── Dish name ────────────────────────────────────────
              _buildSectionLabel('Dish Name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  hintText: 'e.g. Chicken Adobo',
                  prefixIcon:
                      Icon(Icons.restaurant_menu, color: AppTheme.textLight),
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter the dish name'
                    : null,
              ),
              const SizedBox(height: 20),

              // ── Short description ────────────────────────────────
              _buildSectionLabel('Short Description'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'A short description of the dish…',
                ),
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Please enter a short description'
                    : null,
              ),
              const SizedBox(height: 24),

              // ── Categories ───────────────────────────────────────
              _buildTagSectionLabel('Main Ingredients', _selectedIngredients),
              const SizedBox(height: 8),
              _buildChips(Categories.allIngredients, _selectedIngredients),
              const SizedBox(height: 18),

              _buildTagSectionLabel('Cooking Style', _selectedDishTypes),
              const SizedBox(height: 8),
              _buildChips(Categories.allDishTypes, _selectedDishTypes),
              const SizedBox(height: 18),

              _buildTagSectionLabel('Flavors', _selectedFlavors),
              const SizedBox(height: 8),
              _buildChips(Categories.allFlavors, _selectedFlavors),
              const SizedBox(height: 18),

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
              _buildSectionLabel('Ingredients'),
              const SizedBox(height: 4),
              const Text(
                'Upload an image listing the ingredients. Users can tap it to view it full screen.',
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
              _buildSectionLabel('Video Link'),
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

              // ── Submit ───────────────────────────────────────────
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
                    : Text(_isEditing ? 'Save Changes' : 'Submit'),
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

  Widget _buildChips(List<String> options, Set<String> selected) {
    // At the cap the remaining chips go flat rather than vanishing, so the
    // limit is obvious while editing instead of a surprise on save.
    final atCap = selected.length >= Categories.maxTagsPerCategory;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((tag) {
        final active = selected.contains(tag);
        final locked = atCap && !active;

        return FilterChip(
          label: Text(Categories.label(tag)),
          selected: active,
          onSelected: locked
              ? null
              : (_) => setState(() {
                    active ? selected.remove(tag) : selected.add(tag);
                  }),
          selectedColor: AppTheme.primary,
          checkmarkColor: Colors.white,
          labelStyle: TextStyle(
            color: active
                ? Colors.white
                : locked
                    ? AppTheme.textLight
                    : AppTheme.textMedium,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          backgroundColor: Colors.white,
          disabledColor: AppTheme.chipBg,
        );
      }).toList(),
    );
  }

  /// Section heading for a tag group, with a live count against the cap.
  Widget _buildTagSectionLabel(String text, Set<String> selected) {
    final atCap = selected.length >= Categories.maxTagsPerCategory;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildSectionLabel(text),
        Text(
          '${selected.length}/${Categories.maxTagsPerCategory}',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: atCap ? AppTheme.primary : AppTheme.textLight,
          ),
        ),
      ],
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
          height: 150,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.accentSoft, width: 1.5),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_photo_alternate_outlined,
                  size: 40, color: AppTheme.primary),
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
