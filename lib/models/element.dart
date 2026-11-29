import 'package:flutter/material.dart';

import 'ecs.dart';

class ElementData {
  final ElementType type;
  final String name;
  final String description;
  final IconData icon;
  final Color color;
  final bool isFusion;
  final List<ElementType>? ingredients;

  const ElementData({
    required this.type,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    this.isFusion = false,
    this.ingredients,
  });

  static const List<ElementData> baseElements = [
    ElementData(
      type: ElementType.fire,
      name: 'Hỏa (Fire)',
      description:
          'Thiêu đốt pixel, gây sát thương liên tục và nổ lan tàn lửa.',
      icon: Icons.local_fire_department,
      color: Colors.deepOrangeAccent,
    ),
    ElementData(
      type: ElementType.water,
      name: 'Thủy (Water)',
      description: 'Làm ướt pixel, dẫn truyền điện trường và tăng độ lan tỏa.',
      icon: Icons.water_drop,
      color: Colors.blueAccent,
    ),
    ElementData(
      type: ElementType.wind,
      name: 'Phong (Wind)',
      description: 'Tăng 25% tốc xoay (Elf 35%) và +15% tầm vũ khí.',
      icon: Icons.air,
      color: Colors.tealAccent,
    ),
    ElementData(
      type: ElementType.lightning,
      name: 'Lôi (Lightning)',
      description:
          'Khối nhiễm điện nhận thêm 25% sát thương; sét lan 6%, hồi 2 giây. Gặp khối ướt tạo Điện Ướt.',
      icon: Icons.bolt,
      color: Colors.amberAccent,
    ),
    ElementData(
      type: ElementType.earth,
      name: 'Địa (Earth)',
      description:
          'Tăng 35% sát thương va chạm; mỗi 4 lần va chạm tạo chấn động quanh khối.',
      icon: Icons.landscape,
      color: Colors.brown,
    ),
    ElementData(
      type: ElementType.frost,
      name: 'Băng (Frost)',
      description: 'Đông cứng khối: nhận thêm 25% sát thương. Gặp Lửa tạo Tan Chảy.',
      icon: Icons.ac_unit,
      color: Colors.cyanAccent,
    ),
    ElementData(
      type: ElementType.poison,
      name: 'Độc (Poison)',
      description:
          'Ăn mòn HP liên tục trong 4,5 giây; gặp Lôi tạo Quá Tải Độc lan sang ô kề.',
      icon: Icons.coronavirus,
      color: Colors.lightGreenAccent,
    ),
    ElementData(
      type: ElementType.voidDark,
      name: 'Bóng Tối (Void)',
      description: 'Hắc ấn: +30% sát thương khi khối dưới 40% HP, kết liễu khi dưới 8% HP.',
      icon: Icons.brightness_3,
      color: Colors.purpleAccent,
    ),
  ];

  static const List<ElementData> fusionElements = [
    ElementData(
      type: ElementType.mist,
      name: 'Sương Mù (Mist)',
      description: 'Hỏa + Thủy: Vùng sương bán kính 80 gây sát thương liên tục trong 4 giây.',
      icon: Icons.cloud,
      color: Colors.blueGrey,
      isFusion: true,
      ingredients: [ElementType.fire, ElementType.water],
    ),
    ElementData(
      type: ElementType.chainLightning,
      name: 'Nhiễm Điện (Chain Lightning)',
      description: 'Thủy + Lôi: Sét đánh khối ngắm rồi nhảy qua tối đa 24 khối ướt tiếp giáp.',
      icon: Icons.electric_bolt,
      color: Colors.yellowAccent,
      isFusion: true,
      ingredients: [ElementType.water, ElementType.lightning],
    ),
    ElementData(
      type: ElementType.firestorm,
      name: 'Bão Lửa (Firestorm)',
      description: 'Hỏa + Phong: Lốc lửa bám theo bóng 4 giây, mỗi nhịp đốt 8 khối gần nhất.',
      icon: Icons.cyclone,
      color: Colors.orange,
      isFusion: true,
      ingredients: [ElementType.fire, ElementType.wind],
    ),
    ElementData(
      type: ElementType.permafrost,
      name: 'Băng Vĩnh Cửu (Permafrost)',
      description: 'Thủy + Băng: Đóng băng giòn 14 khối: nhận thêm 50% sát thương trong 6 giây.',
      icon: Icons.severe_cold,
      color: Colors.cyan,
      isFusion: true,
      ingredients: [ElementType.water, ElementType.frost],
    ),
    ElementData(
      type: ElementType.superconductor,
      name: 'Siêu Dẫn (Superconductor)',
      description: 'Băng + Lôi: Điện trường lạnh đánh 12 khối; khối đang đông bị Vỡ Băng mất thêm 8% HP tối đa.',
      icon: Icons.flash_on,
      color: Colors.lightBlueAccent,
      isFusion: true,
      ingredients: [ElementType.frost, ElementType.lightning],
    ),
    ElementData(
      type: ElementType.avalanche,
      name: 'Lở Tuyết (Avalanche)',
      description: 'Băng + Địa: Sóng tuyết lan từ điểm ngắm ra hai đầu, nghiền cả hàng pixel.',
      icon: Icons.snowing,
      color: Colors.white70,
      isFusion: true,
      ingredients: [ElementType.frost, ElementType.earth],
    ),
    ElementData(
      type: ElementType.explosiveGas,
      name: 'Khí Nổ (Explosive Gas)',
      description: 'Độc + Hỏa: Kích nổ đám khí độc bán kính 100, tối đa 28 khối.',
      icon: Icons.warning_amber,
      color: Colors.limeAccent,
      isFusion: true,
      ingredients: [ElementType.poison, ElementType.fire],
    ),
    ElementData(
      type: ElementType.acidMelt,
      name: 'Axit Ăn Mòn (Acid Melt)',
      description: 'Độc + Thủy: 20% HP tối đa sát thương thật cho 12 khối, ăn mòn vĩnh viễn 25% HP tối đa.',
      icon: Icons.science,
      color: Colors.greenAccent,
      isFusion: true,
      ingredients: [ElementType.poison, ElementType.water],
    ),
    ElementData(
      type: ElementType.voidVortex,
      name: 'Hố Đen Lôi Đình (Void Vortex)',
      description: 'Bóng Tối + Lôi: Trường điện 2,5 giây giật nhiều nhịp, gắn Hắc ấn và hút vật phẩm.',
      icon: Icons.all_inclusive,
      color: Colors.deepPurpleAccent,
      isFusion: true,
      ingredients: [ElementType.voidDark, ElementType.lightning],
    ),
    ElementData(
      type: ElementType.lavaBurst,
      name: 'Dung Nham (Lava Burst)',
      description: 'Hỏa + Địa: Nổ dung nham bán kính 64, để lại bỏng nặng 4 giây.',
      icon: Icons.volcano,
      color: Colors.redAccent,
      isFusion: true,
      ingredients: [ElementType.fire, ElementType.earth],
    ),
  ];

  static ElementData? findFusion(ElementType a, ElementType b) {
    for (final fusion in fusionElements) {
      final ingredients = fusion.ingredients;
      if (ingredients != null && ingredients.length == 2) {
        if ((ingredients[0] == a && ingredients[1] == b) ||
            (ingredients[0] == b && ingredients[1] == a)) {
          return fusion;
        }
      }
    }
    return null;
  }
}
