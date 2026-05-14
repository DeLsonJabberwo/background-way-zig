const std = @import("std");
const c = std.c;
const Allocator = std.mem.Allocator;
const Io = std.Io;
const EnvironMap = std.process.Environ.Map;

const Config = struct {
    images_dir: []const u8,
};

pub fn GetImagesDir(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap) ![]const u8 {
    const filepath = try std.fs.path.join(allocator, &[_][]const u8{try getConfigHome(allocator, environ_map), "background", "conf.json"});
    std.Io.Dir.accessAbsolute(io, filepath, .{}) catch |err| switch (err) {
        error.FileNotFound => {
            const images_path = try std.fs.path.join(allocator, &[_][]const u8{try getHome(allocator, environ_map), "Pictures", "Backgrounds"});
            const default_config: Config = .{ .images_dir = images_path };
            var out: std.Io.Writer.Allocating = .init(allocator);
            defer out.deinit();

            var stringify: std.json.Stringify = .{
                .writer = &out.writer,
                .options = .{ .whitespace = .indent_tab },
            };

            try stringify.write(default_config);

            const json_string = try out.toOwnedSlice();
            defer allocator.free(json_string);

            const config_dir = try std.fs.path.join(allocator, &[_][]const u8{try getConfigHome(allocator, environ_map), "background"});
            try Io.Dir.cwd().createDirPath(io, config_dir);
            const file = try Io.Dir.cwd().createFile(io, filepath, .{});
            defer file.close(io);
            try file.writePositionalAll(io, json_string, 0);
        },
        else => |e| return e,
    };
    const content = try Io.Dir.cwd().readFileAlloc(io, filepath, allocator, .unlimited);
    const parsed = try std.json.parseFromSlice(Config, allocator, content, .{});
    defer parsed.deinit();

    const images_dir = try allocator.dupe(u8, parsed.value.images_dir);
    return images_dir;
}

pub fn GetCurrentImage(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap) ![]const u8 {
    const filepath = try std.fs.path.join(allocator, &[_][]const u8{try getConfigHome(allocator, environ_map), "background", "current.txt"});
    std.Io.Dir.accessAbsolute(io, filepath, .{}) catch |err| switch (err) {
        error.FileNotFound => {
            const config_dir = try std.fs.path.join(allocator, &[_][]const u8{try getConfigHome(allocator, environ_map), "background"});
            try Io.Dir.cwd().createDirPath(io, config_dir);
            const file = try Io.Dir.cwd().createFile(io, filepath, .{});
            defer file.close(io);
            try file.writePositionalAll(io, "image.png", 0);
        },
        else => |e| return e,
    };
    const content = try Io.Dir.cwd().readFileAlloc(io, filepath, allocator, .unlimited);
    return content;
}

pub fn setCurrentImage(allocator: Allocator, io: std.Io, environ_map: *const EnvironMap, filename: []const u8) !void {
    const filepath = try std.fs.path.join(allocator, &[_][]const u8{try getConfigHome(allocator, environ_map), "background", "current.txt"});
    const file = try Io.Dir.cwd().createFile(io, filepath, .{});
    defer file.close(io);

    try file.writePositionalAll(io, filename, 0);
}

fn getConfigHome(allocator: Allocator, environ_map: *const EnvironMap) ![]const u8 {
    if (environ_map.get("XDG_CONFIG_HOME")) |path| {
        return allocator.dupe(u8, path);
    }
    const home = environ_map.get("HOME") orelse return error.MissingHome;
    return std.fs.path.join(allocator, &[_][]const u8{home, ".config"});
}

fn getHome(allocator: Allocator, environ_map: *const EnvironMap) ![]const u8 {
    if (environ_map.get("HOME")) |path| {
        return allocator.dupe(u8, path);
    } else {
        return error.MissingHome;
    }
}

