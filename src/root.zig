const std = @import("std");
const t = std.testing;

const SENTINAL = std.math.maxInt(u32);

const Handle = struct { idx: u32, gen: u32 };

const SparseArray_Error = error {
    Invalid_Size,
    Array_Full, 
    Invalid_Handle,
};

pub fn SparseArray(T: type, size: u32) type {
    return struct {
        const Self = @This();

        max_arr_idx  : u32, 
        next_free_idx: u32,

        values : [size]T,
        handles: [size]Handle, 

        fn init() SparseArray_Error!Self {
            if (size == std.math.maxInt(u32)) {
                return SparseArray_Error.Invalid_Size; 
            }

            return .{
                .max_arr_idx = 0, 
                .next_free_idx = SENTINAL,  
                .values = undefined, 
                .handles = [_]Handle{.{.idx = SENTINAL, .gen = 0}} ** size,
            };
        }

        fn push(self: *Self, value: T) SparseArray_Error!Handle {

            var index: u32 = 0; 
            if (self.next_free_idx != SENTINAL) {
                index = self.next_free_idx; 
                self.next_free_idx = self.handles[index].idx;
            } else {
                if (self.max_arr_idx >= size - 1) {
                    return SparseArray_Error.Array_Full;
                }
                index = self.max_arr_idx; 
                self.max_arr_idx += 1; 
            }

            self.handles[index].idx = SENTINAL;
            self.values[index] = value; 

            return Handle{ .idx = index, .gen = self.handles[index].gen }; 
        }

        fn remove(self: *Self, handle: Handle) SparseArray_Error!T {
            if (handle.idx >= size - 1) {
                return SparseArray_Error.Invalid_Handle; 
            }

            if (handle.gen != self.handles[handle.idx].gen) {
                return SparseArray_Error.Invalid_Handle; 
            }

            const value = self.values[handle.idx];
            self.handles[handle.idx].gen +|= 1; 
            self.handles[handle.idx].idx = self.next_free_idx; 
            self.next_free_idx = handle.idx; 
            return value; 
        }

        fn get(self: *Self, handle: Handle) SparseArray_Error!T {
            if (handle.idx >= size - 1) {
                return SparseArray_Error.Invalid_Handle; 
            }

            if (handle.gen != self.handles[handle.idx].gen) {
                return SparseArray_Error.Invalid_Handle; 
            }

            return self.values[handle.idx];
        }

    }; 
}

test "Test SparseArray API" {
    var arr = try SparseArray(u32, 10).init(); 
    for (&arr.values) |*value| { value.* = 0; }

    const h1 = try arr.push(1);
    const h2 = try arr.push(2);
    _ = try arr.push(3);
    
    // test values
    var expected = [3]u32{1, 2, 3} ++ ([_]u32{0} ** 7); 
    try t.expectEqual(arr.values, expected); 

    // test get 
    const v1 = try arr.get(h1); 
    try t.expectEqual(v1, 1); 

    const v2 = try arr.remove(h2);
    try t.expectEqual(v2, 2);
    _ = try arr.push(4); 

    expected = [3]u32{1, 4, 3} ++ ([_]u32{0} ** 7); 
    try t.expectEqual(arr.values, expected); 
}
