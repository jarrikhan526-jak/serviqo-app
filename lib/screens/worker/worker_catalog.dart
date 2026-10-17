import 'package:flutter/material.dart';

// Mockup suggestions: the API stores free text and has no category catalogue.
class ServiceCategory {
  final String name;
  final IconData icon;
  final List<String> skills;
  const ServiceCategory(this.name, this.icon, this.skills);
}

const serviceCategories = [
  ServiceCategory('Electrician', Icons.bolt_outlined, [
    'House Wiring',
    'Lighting Installation',
    'Switch & Socket Repair',
    'Circuit Troubleshooting',
    'Fan Installation',
    'MCB & Breaker Repair',
    'Electrical Panel Work',
    'Generator Installation',
    'Solar System Installation',
    'Home Automation'
  ]),
  ServiceCategory('Plumber', Icons.plumbing_outlined, [
    'Leak Repair',
    'Pipe Installation',
    'Drain Cleaning',
    'Bathroom Fittings',
    'Water Tank Installation'
  ]),
  ServiceCategory('Mechanic', Icons.car_repair_outlined,
      ['Engine Repair', 'Oil Change', 'Brake Repair', 'Vehicle Inspection']),
  ServiceCategory('Carpenter', Icons.handyman_outlined,
      ['Furniture Repair', 'Cabinet Installation', 'Door Fitting', 'Woodwork']),
  ServiceCategory('Painter', Icons.format_paint_outlined, [
    'Interior Painting',
    'Exterior Painting',
    'Wall Preparation',
    'Wallpaper Installation'
  ]),
  ServiceCategory('Cleaner', Icons.cleaning_services_outlined,
      ['Home Cleaning', 'Deep Cleaning', 'Office Cleaning', 'Sofa Cleaning']),
  ServiceCategory('AC Technician', Icons.air_outlined,
      ['AC Installation', 'AC Repair', 'AC Servicing', 'Gas Refilling']),
  ServiceCategory('Other', Icons.grid_view_outlined, []),
];

// Visual mappings only: category and skill values remain unchanged.
IconData serviceIcon(String category) => serviceCategories
    .firstWhere((entry) => entry.name == category,
        orElse: () =>
            const ServiceCategory('', Icons.home_repair_service_outlined, []))
    .icon;

IconData skillIcon(String skill) {
  final value = skill.toLowerCase();
  if (value.contains('light')) return Icons.lightbulb_outline;
  if (value.contains('wiring') || value.contains('home')) {
    return Icons.home_outlined;
  }
  if (value.contains('socket') || value.contains('switch')) {
    return Icons.power_outlined;
  }
  if (value.contains('solar')) return Icons.solar_power_outlined;
  if (value.contains('panel') || value.contains('breaker')) {
    return Icons.electrical_services_outlined;
  }
  if (value.contains('fan') || value.contains('ac ')) return Icons.air_outlined;
  if (value.contains('circuit')) return Icons.monitor_heart_outlined;
  if (value.contains('generator')) return Icons.battery_charging_full_outlined;
  return Icons.home_repair_service_outlined;
}
