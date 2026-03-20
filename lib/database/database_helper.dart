import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/post.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  // Database name and version
  static const String _dbName = 'posts.db';
  static const int _dbVersion = 1;

  // Table name and columns
  static const String tablePosts = 'posts';
  static const String columnId = 'id';
  static const String columnTitle = 'title';
  static const String columnContent = 'content';
  static const String columnAuthor = 'author';
  static const String columnCreatedAt = 'created_at';
  static const String columnUpdatedAt = 'updated_at';

  // Get database instance with initialization check
  Future<Database> get database async {
    if (_database != null) return _database!;
    
    try {
      _database = await _initDatabase();
      return _database!;
    } catch (e) {
      throw Exception('Failed to initialize database: $e');
    }
  }

  // Initialize database
  Future<Database> _initDatabase() async {
    try {
      String path = join(await getDatabasesPath(), _dbName);
      
      return await openDatabase(
        path,
        version: _dbVersion,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onOpen: (db) async {
          // Ensure database is ready for queries
          print('Database opened successfully');
        },
      );
    } catch (e) {
      throw Exception('Error opening database: $e');
    }
  }

  // Create tables
  Future<void> _onCreate(Database db, int version) async {
    try {
      await db.execute('''
        CREATE TABLE $tablePosts (
          $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
          $columnTitle TEXT NOT NULL,
          $columnContent TEXT NOT NULL,
          $columnAuthor TEXT NOT NULL,
          $columnCreatedAt TEXT NOT NULL,
          $columnUpdatedAt TEXT
        )
      ''');
      print('Table created successfully');
    } catch (e) {
      throw Exception('Error creating table: $e');
    }
  }

  // Handle database upgrade
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    try {
      if (oldVersion < newVersion) {
        // Add migration logic here for future versions
        print('Upgrading database from $oldVersion to $newVersion');
      }
    } catch (e) {
      throw Exception('Error upgrading database: $e');
    }
  }

  // CRUD Operations with exception handling

  // Create - Insert a new post
  Future<int> insertPost(Post post) async {
    try {
      final db = await database;
      
      // Validate data before insertion
      if (post.title.isEmpty || post.content.isEmpty || post.author.isEmpty) {
        throw Exception('Title, content, and author cannot be empty');
      }

      int id = await db.insert(tablePosts, post.toMap());
      print('Post inserted with ID: $id');
      return id;
    } on DatabaseException catch (e) {
      throw Exception('Database error while inserting: ${e.toString()}');
    } catch (e) {
      throw Exception('Unexpected error while inserting: $e');
    }
  }

  // Read - Get all posts
  Future<List<Post>> getAllPosts() async {
    try {
      final db = await database;
      
      final List<Map<String, dynamic>> maps = await db.query(
        tablePosts,
        orderBy: '$columnCreatedAt DESC',
      );

      // Handle empty database
      if (maps.isEmpty) {
        return [];
      }

      // Validate and convert each record
      return List.generate(maps.length, (i) {
        try {
          return Post.fromMap(maps[i]);
        } catch (e) {
          print('Error parsing post at index $i: $e');
          // Skip corrupted data by returning null and filtering later
          return null;
        }
      }).whereType<Post>().toList(); // Remove null entries
      
    } on DatabaseException catch (e) {
      throw Exception('Database error while fetching posts: ${e.toString()}');
    } catch (e) {
      throw Exception('Unexpected error while fetching posts: $e');
    }
  }

  // Read - Get single post by ID
  Future<Post?> getPost(int id) async {
    try {
      final db = await database;
      
      final List<Map<String, dynamic>> maps = await db.query(
        tablePosts,
        where: '$columnId = ?',
        whereArgs: [id],
      );

      if (maps.isEmpty) {
        return null;
      }

      return Post.fromMap(maps.first);
      
    } on DatabaseException catch (e) {
      throw Exception('Database error while fetching post: ${e.toString()}');
    } catch (e) {
      throw Exception('Unexpected error while fetching post: $e');
    }
  }

  // Update - Update existing post
  Future<int> updatePost(Post post) async {
    try {
      final db = await database;
      
      // Validate data before update
      if (post.id == null) {
        throw Exception('Post ID cannot be null for update');
      }
      
      if (post.title.isEmpty || post.content.isEmpty || post.author.isEmpty) {
        throw Exception('Title, content, and author cannot be empty');
      }

      // Update the updatedAt timestamp
      post.updatedAt = DateTime.now();

      return await db.update(
        tablePosts,
        post.toMap(),
        where: '$columnId = ?',
        whereArgs: [post.id],
      );
      
    } on DatabaseException catch (e) {
      throw Exception('Database error while updating: ${e.toString()}');
    } catch (e) {
      throw Exception('Unexpected error while updating: $e');
    }
  }

  // Delete - Delete post by ID
  Future<int> deletePost(int id) async {
    try {
      final db = await database;
      
      return await db.delete(
        tablePosts,
        where: '$columnId = ?',
        whereArgs: [id],
      );
      
    } on DatabaseException catch (e) {
      throw Exception('Database error while deleting: ${e.toString()}');
    } catch (e) {
      throw Exception('Unexpected error while deleting: $e');
    }
  }

  // Delete all posts (optional utility)
  Future<int> deleteAllPosts() async {
    try {
      final db = await database;
      return await db.delete(tablePosts);
    } catch (e) {
      throw Exception('Error deleting all posts: $e');
    }
  }

  // Search posts by title or content
  Future<List<Post>> searchPosts(String query) async {
    try {
      final db = await database;
      
      final List<Map<String, dynamic>> maps = await db.query(
        tablePosts,
        where: '$columnTitle LIKE ? OR $columnContent LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: '$columnCreatedAt DESC',
      );

      return List.generate(maps.length, (i) => Post.fromMap(maps[i]));
      
    } catch (e) {
      throw Exception('Error searching posts: $e');
    }
  }

  // Close database
  Future<void> close() async {
    try {
      final db = await database;
      await db.close();
      _database = null;
    } catch (e) {
      throw Exception('Error closing database: $e');
    }
  }
}