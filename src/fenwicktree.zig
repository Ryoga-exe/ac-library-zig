const std = @import("std");
const Allocator = std.mem.Allocator;
const assert = std.debug.assert;

/// Fenwick Tree (Binary‑Indexed Tree)
/// Reference: https://en.wikipedia.org/wiki/Fenwick_tree
///
/// This is a wrapper around a tree of element type T.
/// Initialize with `init`.
pub fn FenwickTree(comptime T: type) type {
    return struct {
        const Self = @This();
        /// logical length of the array
        n: usize,
        /// internal 1‑based tree representation
        data: []T,
        allocator: Allocator,

        /// Creates an empty tree of length `n`, initialised with the identity.
        /// Deinitialize with `deinit`.
        ///
        /// # Constraints
        ///
        /// - $0 \leq n < 10^8$
        ///
        /// # Complexity
        ///
        /// - $O(n)$
        pub fn init(allocator: Allocator, n: usize) !Self {
            const self = Self{
                .n = n,
                .data = try allocator.alloc(T, n),
                .allocator = allocator,
            };
            @memset(self.data, op.e());
            return self;
        }

        /// Release all allocated memory.
        pub fn deinit(self: *Self) void {
            self.allocator.free(self.data);
        }

        /// Processes `a[idx] += x`.
        ///
        /// # Constraints
        ///
        /// - $0 \leq idx < n$
        ///
        /// # Panics
        ///
        /// Panics if the above constraints are not satisfied.
        ///
        /// # Complexity
        ///
        /// - $O(\log n)$
        pub fn add(self: *Self, idx: usize, val: T) void {
            assert(idx < self.n);
            var p = idx + 1;
            while (p <= self.n) {
                self.data[p - 1] = op.add(self.data[p - 1], val);
                p += p & (~p +% 1);
            }
        }

        /// Returns `a[l] + a[l + 1] + ... + a[r - 1]`.
        ///
        /// # Constraints
        ///
        /// - $0 \leq l \leq r \leq n$
        ///
        /// # Panics
        ///
        /// Panics if the above constraints are not satisfied.
        ///
        /// # Complexity
        ///
        /// - $O(\log n)$
        pub fn sum(self: *Self, l: usize, r: usize) T {
            assert(l <= r and r <= self.n);
            return op.sub(self.accum(r), self.accum(l));
        }

        /// Internal helper, prefix sum of `[0, idx)`.
        fn accum(self: *Self, idx: usize) T {
            var r = idx;
            var s = op.e();
            while (r > 0) {
                s = op.add(s, self.data[r - 1]);
                r &= r - 1;
            }
            return s;
        }

        const op = struct {
            inline fn e() T {
                return switch (@typeInfo(T)) {
                    .int, .float, .comptime_int, .comptime_float => 0,
                    else => if (comptime std.meta.hasFn(T, "init"))
                        T.init(0)
                    else
                        @compileError("FenwickTree is not supported for " ++ @typeName(T)),
                };
            }

            inline fn add(a: T, b: T) T {
                return switch (@typeInfo(T)) {
                    .int, .float, .comptime_int, .comptime_float => a +% b,
                    else => if (comptime std.meta.hasFn(T, "add"))
                        a.add(b)
                    else
                        @compileError("FenwickTree is not supported for " ++ @typeName(T)),
                };
            }

            inline fn sub(a: T, b: T) T {
                return switch (@typeInfo(T)) {
                    .int, .float, .comptime_int, .comptime_float => a -% b,
                    else => if (comptime std.meta.hasFn(T, "sub"))
                        a.sub(b)
                    else
                        @compileError("FenwickTree is not supported for " ++ @typeName(T)),
                };
            }
        };
    };
}

test "FenwickTree works" {
    const allocator = std.testing.allocator;
    var bit = try FenwickTree(i64).init(allocator, 5);
    defer bit.deinit();
    // [1, 2, 3, 4, 5]
    for (0..5) |i| {
        bit.add(i, @intCast(i + 1));
    }
    try std.testing.expectEqual(@as(i64, 15), bit.sum(0, 5));
    try std.testing.expectEqual(@as(i64, 10), bit.sum(0, 4));
    try std.testing.expectEqual(@as(i64, 5), bit.sum(1, 3));

    // [1, 2, 6, 4, 5]
    bit.add(2, 3);
    try std.testing.expectEqual(@as(i64, 18), bit.sum(0, 5));
    try std.testing.expectEqual(@as(i64, 12), bit.sum(1, 4));
    try std.testing.expectEqual(@as(i64, 6), bit.sum(2, 3));
}

test "FenwickTree with ModInt" {
    const allocator = std.testing.allocator;
    const Mint = @import("modint.zig").StaticModint(7);
    var bit = try FenwickTree(Mint).init(allocator, 5);
    defer bit.deinit();
    // [1, 2, 3, 4, 5]
    for (0..5) |i| {
        bit.add(i, Mint.raw(i + 1));
    }
    try std.testing.expectEqual(1, bit.sum(0, 5).as(u32));
    try std.testing.expectEqual(3, bit.sum(0, 4).as(u32));
    try std.testing.expectEqual(5, bit.sum(1, 3).as(u32));

    // [1, 2, 0, 4, 5]
    bit.add(2, Mint.raw(4));
    try std.testing.expectEqual(5, bit.sum(0, 5).as(u32));
    try std.testing.expectEqual(6, bit.sum(1, 4).as(u32));
    try std.testing.expectEqual(0, bit.sum(2, 3).as(u32));
}
