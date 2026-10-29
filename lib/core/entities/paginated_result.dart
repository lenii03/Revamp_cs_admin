import 'package:equatable/equatable.dart';

class PaginatedResult<T> extends Equatable {
  const PaginatedResult({
    required this.items,
    required this.currentPage,
    required this.perPage,
    required this.totalItems,
    required this.totalPages,
  });

  const PaginatedResult.empty({required this.currentPage, required this.perPage})
    : items = const [],
      totalItems = 0,
      totalPages = 0;

  final List<T> items;
  final int currentPage;
  final int perPage;
  final int totalItems;
  final int totalPages;

  @override
  List<Object?> get props => [
    items,
    currentPage,
    perPage,
    totalItems,
    totalPages,
  ];
}
