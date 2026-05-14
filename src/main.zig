const std = @import("std");

const images = @import("images.zig");
const config = @import("config.zig");

pub fn main(init: std.process.Init) !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const allocator = arena.allocator();

    const io = init.io;
    var buf: [4096]u8 = undefined;
    var file_writer: std.Io.File.Writer = .init(.stdout(), io, &buf);

    const environ_map = init.environ_map;

    const args = try init.minimal.args.toSlice(allocator);

    var action_type: ActionType = .set_current;
    if (args.len == 1) {
        action_type = ActionType.set_current;
    } else if (args.len == 2) {
        const first: []const u8 = args[1];
        if (std.mem.eql(u8, first, "-c") or std.mem.eql(u8, first, "--current")) {
            action_type = ActionType.set_current;
        } else if (std.mem.eql(u8, first, "-r") or std.mem.eql(u8, first, "--random")) {
            action_type = ActionType.set_random;
        } else if (std.mem.eql(u8, first, "-l") or std.mem.eql(u8, first, "--ls") or std.mem.eql(u8, first, "--list")) {
            action_type = ActionType.list_images;
        } else if (std.mem.eql(u8, first, "-h") or std.mem.eql(u8, first, "--help")) {
            action_type = ActionType.print_help;
        } else {
            action_type = ActionType.set_image;
        }
        //const action_name = std.enums.tagName(ActionType, action_type) orelse unreachable;
        //std.debug.print("Action: {s}\n", .{action_name});
    } else {
        try file_writer.interface.print("Invalid format:\n\n", .{});
        try file_writer.interface.flush();
        try images.printHelp(&file_writer.interface);
        std.process.exit(2);
    }

    const action = switch (action_type) {
        .set_current => images.setCurrent(allocator, io, environ_map),
        .set_image => images.setImage(allocator, io, environ_map, args[1]),
        .set_random => images.setRandom(allocator, io, &file_writer.interface, environ_map),
        .list_images => images.listImages(allocator, io, &file_writer.interface, environ_map),
        .print_help => images.printHelp(&file_writer.interface),
    };
    action catch |err| {
        std.debug.print("\n", .{});
        switch (err) {
            error.CurrentFileNotFound => {
                const current = config.GetCurrentImage(allocator, io, environ_map) catch |e| {
                    std.debug.print("Failed to read current.txt: {s}\n", .{@errorName(e)});
                    return err;
                };
                std.debug.print("Failed to find image from current.txt: {s}\n", .{current});
            },
            error.PassedFileNotFound => std.debug.print("Failed to find image: {s}\n", .{args[1]}),
            error.MissingHome => std.debug.print("Error: HOME not set\n", .{}),
            else => std.debug.print("Error: {s}\n", .{@errorName(err)}),
        }
        std.debug.print("\n", .{});
    };


}

const ActionType = enum(u8) {
    set_current,
    set_image,
    set_random,
    list_images,
    print_help,
};
