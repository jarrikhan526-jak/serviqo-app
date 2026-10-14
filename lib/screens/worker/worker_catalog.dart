import 'package:flutter/material.dart';

// Mockup suggestions: the API stores free text and has no category catalogue.
class ServiceCategory {
  final String name;
  final IconData icon;
  final List<String> skills;
  const ServiceCategory(this.name, this.icon, this.skills);
}

const serviceCategories = [
  ServiceCategory('Electrician', Icons.bolt, [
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
  ServiceCategory('Plumber', Icons.plumbing, [
    'Leak Repair',
    'Pipe Installation',
    'Drain Cleaning',
    'Bathroom Fittings',
    'Water Tank Installation'
  ]),
  ServiceCategory('Mechanic', Icons.directions_car,
      ['Engine Repair', 'Oil Change', 'Brake Repair', 'Vehicle Inspection']),
  ServiceCategory('Carpenter', Icons.handyman,
      ['Furniture Repair', 'Cabinet Installation', 'Door Fitting', 'Woodwork']),
  ServiceCategory('Painter', Icons.format_paint, [
    'Interior Painting',
    'Exterior Painting',
    'Wall Preparation',
    'Wallpaper Installation'
  ]),
  ServiceCategory('Cleaner', Icons.cleaning_services,
      ['Home Cleaning', 'Deep Cleaning', 'Office Cleaning', 'Sofa Cleaning']),
  ServiceCategory('AC Technician', Icons.air,
      ['AC Installation', 'AC Repair', 'AC Servicing', 'Gas Refilling']),
  ServiceCategory('Other', Icons.grid_view, []),
];
