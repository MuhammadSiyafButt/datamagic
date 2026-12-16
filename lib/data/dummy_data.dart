import 'package:flutter/material.dart';

/// Dummy sales data for the dashboard.
///
/// All values are hardcoded so there is no backend or API call.
/// Later you can replace this list with real data from file parsing.
class MonthSales {
  final String month;
  final double sales;
  MonthSales({required this.month, required this.sales});
}

class CategorySales {
  final String category;
  final double value;
  final Color color;
  CategorySales({
    required this.category,
    required this.value,
    required this.color,
  });
}

class PriceQuantity {
  final double price;
  final double quantity;
  PriceQuantity({required this.price, required this.quantity});
}

class ProductSales {
  final String product;
  final double sales;
  ProductSales({required this.product, required this.sales});
}

class DummyData {
  // ---------- Summary stats ----------
  static const int totalRows = 1250;
  static const int totalColumns = 8;
  static const double averageSale = 245.60;
  static const double maxSale = 1280.00;

  // ---------- Monthly sales (Bar chart) ----------
  static final List<MonthSales> monthlySales = [
    MonthSales(month: 'Jan', sales: 1200),
    MonthSales(month: 'Feb', sales: 1500),
    MonthSales(month: 'Mar', sales: 1100),
    MonthSales(month: 'Apr', sales: 1800),
    MonthSales(month: 'May', sales: 1600),
    MonthSales(month: 'Jun', sales: 2100),
    MonthSales(month: 'Jul', sales: 1900),
    MonthSales(month: 'Aug', sales: 2300),
    MonthSales(month: 'Sep', sales: 2000),
    MonthSales(month: 'Oct', sales: 2500),
    MonthSales(month: 'Nov', sales: 2200),
    MonthSales(month: 'Dec', sales: 2800),
  ];

  // ---------- Sales by category (Pie chart) ----------
  static final List<CategorySales> categories = [
    CategorySales(category: 'Electronics', value: 35, color: Colors.deepPurple),
    CategorySales(category: 'Clothing', value: 25, color: Colors.indigo),
    CategorySales(category: 'Home & Kitchen', value: 20, color: Colors.teal),
    CategorySales(category: 'Sports', value: 12, color: Colors.orange),
    CategorySales(category: 'Books', value: 8, color: Colors.pink),
  ];

  // ---------- Price vs Quantity (Scatter chart) ----------
  static final List<PriceQuantity> scatterData = [
    PriceQuantity(price: 10.5, quantity: 50),
    PriceQuantity(price: 25.0, quantity: 30),
    PriceQuantity(price: 50.0, quantity: 20),
    PriceQuantity(price: 75.0, quantity: 15),
    PriceQuantity(price: 100.0, quantity: 10),
    PriceQuantity(price: 150.0, quantity: 8),
    PriceQuantity(price: 200.0, quantity: 5),
    PriceQuantity(price: 300.0, quantity: 3),
    PriceQuantity(price: 500.0, quantity: 2),
    PriceQuantity(price: 1000.0, quantity: 1),
  ];

  // ---------- Top 5 products (Bar chart) ----------
  static final List<ProductSales> topProducts = [
    ProductSales(product: 'Laptop Pro', sales: 3400),
    ProductSales(product: 'Smartphone X', sales: 2800),
    ProductSales(product: 'Wireless Headphones', sales: 1900),
    ProductSales(product: 'Smart Watch', sales: 1600),
    ProductSales(product: 'Tablet Mini', sales: 1300),
  ];

  // ---------- Raw data table (50 rows x 5 columns) ----------
  static const List<String> tableHeaders = [
    'Order ID',
    'Customer',
    'Product',
    'Amount',
    'Date',
  ];

  static final List<List<String>> tableRows = [
    ['ORD-1001', 'Ahmad Khan', 'Laptop Pro', '\$1,200', '01 Oct 2026'],
    ['ORD-1002', 'Sara Ahmed', 'Smartphone X', '\$850', '02 Oct 2026'],
    ['ORD-1003', 'Ali Raza', 'Wireless Headphones', '\$150', '03 Oct 2026'],
    ['ORD-1004', 'Fatima Noor', 'Smart Watch', '\$200', '04 Oct 2026'],
    ['ORD-1005', 'Usman Tariq', 'Tablet Mini', '\$450', '05 Oct 2026'],
    ['ORD-1006', 'Ayesha Malik', 'Laptop Pro', '\$1,200', '06 Oct 2026'],
    ['ORD-1007', 'Bilal Hassan', 'Smartphone X', '\$850', '07 Oct 2026'],
    ['ORD-1008', 'Zainab Ali', 'Wireless Headphones', '\$150', '08 Oct 2026'],
    ['ORD-1009', 'Hamza Javed', 'Smart Watch', '\$200', '09 Oct 2026'],
    ['ORD-1010', 'Hira Shah', 'Tablet Mini', '\$450', '10 Oct 2026'],
    ['ORD-1011', 'Omar Farooq', 'Laptop Pro', '\$1,200', '11 Oct 2026'],
    ['ORD-1012', 'Maria Rehman', 'Smartphone X', '\$850', '12 Oct 2026'],
    [
      'ORD-1013',
      'Kashif Mehmood',
      'Wireless Headphones',
      '\$150',
      '13 Oct 2026',
    ],
    ['ORD-1014', 'Nida Siddiqui', 'Smart Watch', '\$200', '14 Oct 2026'],
    ['ORD-1015', 'Tariq Mahmood', 'Tablet Mini', '\$450', '15 Oct 2026'],
    ['ORD-1016', 'Rabia Basri', 'Laptop Pro', '\$1,200', '16 Oct 2026'],
    ['ORD-1017', 'Imran Ali', 'Smartphone X', '\$850', '17 Oct 2026'],
    [
      'ORD-1018',
      'Sadia Parveen',
      'Wireless Headphones',
      '\$150',
      '18 Oct 2026',
    ],
    ['ORD-1019', 'Farhan Akhtar', 'Smart Watch', '\$200', '19 Oct 2026'],
    ['ORD-1020', 'Amina Bibi', 'Tablet Mini', '\$450', '20 Oct 2026'],
    ['ORD-1021', 'Kamran Shah', 'Laptop Pro', '\$1,200', '21 Oct 2026'],
    ['ORD-1022', 'Shazia Noor', 'Smartphone X', '\$850', '22 Oct 2026'],
    ['ORD-1023', 'Junaid Iqbal', 'Wireless Headphones', '\$150', '23 Oct 2026'],
    ['ORD-1024', 'Nausheen Aziz', 'Smart Watch', '\$200', '24 Oct 2026'],
    ['ORD-1025', 'Sabir Hussain', 'Tablet Mini', '\$450', '25 Oct 2026'],
    ['ORD-1026', 'Mona Saleem', 'Laptop Pro', '\$1,200', '26 Oct 2026'],
    ['ORD-1027', 'Waqas Ahmed', 'Smartphone X', '\$850', '27 Oct 2026'],
    [
      'ORD-1028',
      'Samina Kousar',
      'Wireless Headphones',
      '\$150',
      '28 Oct 2026',
    ],
    ['ORD-1029', 'Nauman Khalid', 'Smart Watch', '\$200', '29 Oct 2026'],
    ['ORD-1030', 'Farzana Begum', 'Tablet Mini', '\$450', '30 Oct 2026'],
    ['ORD-1031', 'Danish Malik', 'Laptop Pro', '\$1,200', '31 Oct 2026'],
    ['ORD-1032', 'Shabana Ibrahim', 'Smartphone X', '\$850', '01 Nov 2026'],
    ['ORD-1033', 'Rashid Latif', 'Wireless Headphones', '\$150', '02 Nov 2026'],
    ['ORD-1034', 'Nargis Sultana', 'Smart Watch', '\$200', '03 Nov 2026'],
    ['ORD-1035', 'Arif Hussain', 'Tablet Mini', '\$450', '04 Nov 2026'],
    ['ORD-1036', 'Saima Rafiq', 'Laptop Pro', '\$1,200', '05 Nov 2026'],
    ['ORD-1037', 'Mujahid Ali', 'Smartphone X', '\$850', '06 Nov 2026'],
    [
      'ORD-1038',
      'Shahnaz Akhtar',
      'Wireless Headphones',
      '\$150',
      '07 Nov 2026',
    ],
    ['ORD-1039', 'Muneeb Ur Rehman', 'Smart Watch', '\$200', '08 Nov 2026'],
    ['ORD-1040', 'Zoya Sheikh', 'Tablet Mini', '\$450', '09 Nov 2026'],
    ['ORD-1041', 'Salman Butt', 'Laptop Pro', '\$1,200', '10 Nov 2026'],
    ['ORD-1042', 'Tehmina Ashraf', 'Smartphone X', '\$850', '11 Nov 2026'],
    [
      'ORD-1043',
      'Javed Chaudhry',
      'Wireless Headphones',
      '\$150',
      '12 Nov 2026',
    ],
    ['ORD-1044', 'Bushra Naeem', 'Smart Watch', '\$200', '13 Nov 2026'],
    ['ORD-1045', 'Adnan Qureshi', 'Tablet Mini', '\$450', '14 Nov 2026'],
    ['ORD-1046', 'Sonia Mirza', 'Laptop Pro', '\$1,200', '15 Nov 2026'],
    ['ORD-1047', 'Aslam Pervez', 'Smartphone X', '\$850', '16 Nov 2026'],
    ['ORD-1048', 'Nadia Jamil', 'Wireless Headphones', '\$150', '17 Nov 2026'],
    ['ORD-1049', 'Irfan Gondal', 'Smart Watch', '\$200', '18 Nov 2026'],
    ['ORD-1050', 'Shabbir Hussain', 'Tablet Mini', '\$450', '19 Nov 2026'],
  ];
}
