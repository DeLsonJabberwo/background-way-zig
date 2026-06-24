const std = @import("std");
const Allocator = std.mem.Allocator;
const EnvironMap = std.process.Environ.Map;
const ArrayList = std.ArrayList;
const FileWriter = std.Io.Writer;

const config = @import("config.zig");

pub fn setCurrent(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap) !void {
    const current: []const u8 = try config.GetCurrentImage(allocator, io, environ_map);
    setImageToFile(allocator, io, environ_map, current) catch |err| switch (err) {
        error.FileNotFound => {
            return error.CurrentFileNotFound;
        },
        else => return err,
    };
}

pub fn setImage(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap, root: []const u8) !void {
    const filename: []const u8 = NameToFilename(allocator, io, environ_map, root) catch |err| switch (err) {
        error.FileNotFound => {
            return error.PassedFileNotFound;
        },
        else => return err,
    };
    setImageToFile(allocator, io, environ_map, filename) catch |err| switch (err) {
        error.FileNotFound => {
            return error.PassedFileNotFound;
        },
        else => return err,
    };
}

pub fn setRandom(allocator: Allocator, io: std.Io, stdout: *FileWriter, environ_map: *const EnvironMap) !void {
    const image_list = try GetImageList(allocator, io, environ_map);
    const count = image_list.filenames.len;

    var source: std.Random.IoSource = .{ .io = io };
    const random = source.interface();

    const random_ind = random.intRangeAtMost(usize, 0, count - 1);

    try stdout.print(
        \\
        \\Randomly selected image: {s}
        \\
        , .{image_list.roots[random_ind]});
    try stdout.print("\n", .{});
    try stdout.flush();
    try setImageToFile(allocator, io, environ_map, image_list.filenames[random_ind]);
}

pub fn listImages(allocator: Allocator, io: std.Io, stdout: *FileWriter, environ_map: *const EnvironMap) !void {
    const image_list = try GetImageList(allocator, io, environ_map);
    try stdout.print("\n", .{});
    for (image_list.roots, image_list.filenames) |root, filename| {
        try stdout.print("{s:<30}[{s}]\n", .{root, filename});
    }
    try stdout.print("\n", .{});
    try stdout.flush();
}

pub fn printHelp(stdout: *FileWriter) !void {
    try stdout.print(
        \\Usage:
        \\
        \\background - Set background on wayland
        \\
        \\Usage: background [image_name]
        \\
        \\Usage: background <option>
        \\
        \\Options:
        \\  -c, --current         Sets to the current background
        \\  -r, --random          Sets to a random background in the directory
        \\  -l, --ls, --list      Lists the images in the directory
        \\  -h, --help            Prints this help
        \\
        , .{});
    try stdout.print("\n", .{});
    try stdout.flush();
}

fn setImageToFile(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap, filename: []const u8) !void {
    const path = try std.fs.path.join(allocator, &[_][]const u8{try config.GetImagesDir(allocator, io, environ_map), filename});
    try std.Io.Dir.accessAbsolute(io, path, .{});

    _ = try std.process.spawn(io, .{
        .argv = &.{
        "swaybg",
        "-i", path,
        "-m", "fill",
        },
        .stdin = .ignore,
        .stdout = .ignore,
        .stderr = .ignore,
    });
    
    const count_cmd = try std.process.run(allocator, io, .{
        .argv = &.{"bash", "-c", "ps -ef | grep swaybg | wc -l"},
    });
    defer allocator.free(count_cmd.stdout);
    defer allocator.free(count_cmd.stderr);
    const trimmed = std.mem.trim(u8, count_cmd.stdout, &std.ascii.whitespace);
    const count = try std.fmt.parseInt(u32, trimmed, 10);
    if (count > 2) {
        try io.sleep(.fromMilliseconds(500), .awake);
        _ = try std.process.run(allocator, io, .{
            .argv = &.{ "pkill", "-o", "swaybg" },
        });
    }


    try config.setCurrentImage(allocator, io, environ_map, filename);
}

fn NameToFilename(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap, name: []const u8) ![]const u8 {
    const lists = try GetImageList(allocator, io, environ_map);
    for (lists.roots, 0..) |root, index| {
        if (std.mem.eql(u8, root, name)) {
            return lists.filenames[index];
        }
    }
    return error.FileNotFound;
}

fn GetImageList(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap) !struct { roots: [][]const u8, filenames: [][]const u8 } {
    const images_path: []const u8 = try config.GetImagesDir(allocator, io, environ_map);
    var dir = try std.Io.Dir.openDirAbsolute(io, images_path, .{
        .iterate = true,
    });
    defer dir.close(io);

    var i: u32 = 0;
    const ImageEntry = struct {
        root: []const u8,
        filename: []const u8,
    };
    var images: ArrayList(ImageEntry) = .empty;
    defer images.deinit(allocator);
    var walker = dir.iterate();
    while (try walker.next(io)) |entry| {
        switch (entry.kind) {
            .file => {
                try images.append(allocator, .{
                    .root = try allocator.dupe(u8, FilenameToRoot(entry.name)),
                    .filename = try allocator.dupe(u8, entry.name)
                });
            },
            else => {
                continue;
            }
        }
        i += 1;
    }
    std.mem.sort(ImageEntry, images.items, {}, struct {
        fn lessThan(_: void, a: ImageEntry, b: ImageEntry) bool {
            return std.mem.lessThan(u8, a.filename, b.filename);
        }
    }.lessThan);
    const roots_arr: [][]const u8 = try allocator.alloc([]const u8, images.items.len);
    const filenames_arr: [][]const u8 = try allocator.alloc([]const u8, images.items.len);
    for (images.items, 0..) |item,j| {
        roots_arr[j] = item.root;
        filenames_arr[j] = item.filename;
    }
    return .{ .roots = roots_arr, .filenames = filenames_arr };
}

fn FilenameToRoot(filename: []const u8) []const u8 {
    return std.fs.path.stem(filename);
}

