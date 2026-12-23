import 'package:material_ui/material_ui.dart';

import '../widgets/app_icons.dart';
import 'geo.dart';

/// A kind of item people swap.
class Category {
  const Category(this.id, this.en, this.ar, this.icon, this.color);

  final String id;
  final String en;
  final String ar;
  final IconData icon;
  final Color color;

  String label(bool arabic) => arabic ? ar : en;
}

/// Ordered roughly by how often people swap them, grouped by colour family
/// (tech blues and violets, home teals and greens, vehicles reds, fashion
/// pinks, kids corals, hobbies purples). Ids are stored in the database, so
/// never rename one; add new ones instead. A removed id (like the old
/// 'camping') simply shows as Other.
const categories = <Category>[
  Category('phones', 'Phones & accessories', 'هواتف وإكسسوارات', AppIcons.phones, Color(0xFF5B5BF6)),
  Category('women', 'Women', 'نسائي', AppIcons.women, Color(0xFFDB2777)),
  // 'clothes' has always been the men's category.
  Category('clothes', 'Men', 'رجالي', AppIcons.clothes, Color(0xFF6366F1)),
  Category('personal_care', 'Personal care', 'عناية شخصية', AppIcons.personalCare, Color(0xFF0D9488)),
  Category('electronics', 'Electronics', 'إلكترونيات', AppIcons.electronics, Color(0xFF3B82F6)),
  Category('computers', 'Computers & laptops', 'كمبيوتر ولابتوب', AppIcons.computers, Color(0xFF2563EB)),
  Category('games', 'Video games', 'ألعاب فيديو', AppIcons.games, Color(0xFF8B5CF6)),
  Category('tablets', 'Tablets & iPads', 'تابلت وآيباد', AppIcons.tablets, Color(0xFF7C3AED)),
  Category('cameras', 'Cameras & photo', 'كاميرات وتصوير', AppIcons.cameras, Color(0xFF0EA5E9)),
  Category('tv_audio', 'Screens & audio', 'شاشات وصوتيات', AppIcons.tvAudio, Color(0xFF4F46E5)),
  Category('appliances', 'Home appliances', 'أجهزة كهربائية', AppIcons.appliances, Color(0xFF0D9488)),
  Category('home', 'Kitchen & home', 'المطبخ والبيت', AppIcons.kitchen, Color(0xFF059669)),
  Category('furniture', 'Furniture', 'أثاث', AppIcons.furniture, Color(0xFF0F766E)),
  Category('decor', 'Decor & lighting', 'ديكور وإنارة', AppIcons.decor, Color(0xFF14B8A6)),
  Category('garden', 'Plants & garden', 'نباتات وحدائق', AppIcons.garden, Color(0xFF16A34A)),
  Category('tools', 'Tools & DIY', 'عِدّة وأدوات', AppIcons.tools, Color(0xFF64748B)),
  Category('cars', 'Cars', 'سيارات', AppIcons.cars, Color(0xFFE11D48)),
  Category('car_parts', 'Car parts & extras', 'قطع ولوازم سيارات', AppIcons.carParts, Color(0xFFBE123C)),
  Category('bikes', 'Bikes & scooters', 'دراجات وسكوترات', AppIcons.bikes, Color(0xFFF43F5E)),
  Category('shoes_bags', 'Shoes & bags', 'أحذية وشنط', AppIcons.shoesBags, Color(0xFFC026D3)),
  Category('watches', 'Watches & jewelry', 'ساعات ومجوهرات', AppIcons.watches, Color(0xFF9333EA)),
  Category('beauty', 'Perfume & makeup', 'عطور ومكياج', AppIcons.beauty, Color(0xFFEC4899)),
  Category('kids', 'Toys & kids', 'ألعاب أطفال', AppIcons.kids, Color(0xFFFB7185)),
  Category('baby', 'Baby gear', 'مستلزمات مواليد', AppIcons.baby, Color(0xFFF472B6)),
  Category('books', 'Books & novels', 'كتب وروايات', AppIcons.books, Color(0xFF0891B2)),
  Category('school', 'School & office', 'قرطاسية ومكتب', AppIcons.school, Color(0xFF0284C7)),
  Category('music', 'Musical instruments', 'آلات موسيقية', AppIcons.music, Color(0xFF7E22CE)),
  Category('sports', 'Sports & football', 'رياضة وكرة', AppIcons.sports, Color(0xFF22C55E)),
  Category('fitness', 'Fitness gear', 'أجهزة لياقة', AppIcons.fitness, Color(0xFF15803D)),
  Category('pets', 'Pets & supplies', 'حيوانات أليفة', AppIcons.pets, Color(0xFFA16207)),
  Category('art', 'Art & handmade', 'فنون وأشغال يدوية', AppIcons.art, Color(0xFFD946EF)),
  Category('collectibles', 'Antiques & collectibles', 'تحف ومقتنيات', AppIcons.collectibles, Color(0xFFB45309)),
  Category('tickets', 'Vouchers & tickets', 'قسائم وتذاكر', AppIcons.tickets, Color(0xFF0E7490)),
  Category('other', 'Other things', 'أشياء أخرى', AppIcons.other, Color(0xFF64748B)),
];

Category categoryById(String id) => categories.firstWhere((c) => c.id == id, orElse: () => categories.last);

/// Item condition.
class Condition {
  const Condition(this.id, this.en, this.ar, this.color);

  final String id;
  final String en;
  final String ar;
  final Color color;

  String label(bool arabic) => arabic ? ar : en;
}

const conditions = <Condition>[
  Condition('new', 'New', 'جديد', Color(0xFF12B76A)),
  Condition('like_new', 'Like new', 'شبه جديد', Color(0xFF0EA5E9)),
  Condition('good', 'Good', 'جيد', Color(0xFF8B5CF6)),
  Condition('used', 'Used', 'مستعمل', Color(0xFF94A3B8)),
];

Condition conditionById(String id) => conditions.firstWhere((c) => c.id == id, orElse: () => conditions.last);

/// Display name for a stored city (see [Geo.cityLabel]).
String cityLabel(String value, bool arabic) => Geo.cityLabel(value, arabic);
