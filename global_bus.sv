interface systolic_bus_if
import global_package::*;
#(parameter int W, parameter int N)
(
);
    wire rst;
    wire passive_to_active;
    wire move_accumulator_ram;
    wire accumulate;
    wire [W-1:0] input_weight_wirebus[0:N-1][0:N-1]; // one wire for each p
    wire [W-1:0] input_activation_row_to_systolic_wires[0:N-1];

    logic [W-1:0] last_accumulator_ram_col_filled[0:N-1];
    register_packet_t last_accumulator_ram_col_idx_filled;

    modport master (
        input last_accumulator_ram_col_filled, last_accumulator_ram_col_idx_filled,
        output rst, passive_to_active, move_accumulator_ram, accumulate, input_weight_wirebus, input_activation_row_to_systolic_wires
    );

    modport slave (
        input rst, passive_to_active, move_accumulator_ram, accumulate, input_weight_wirebus, input_activation_row_to_systolic_wires,
        output last_accumulator_ram_col_filled, last_accumulator_ram_col_idx_filled
    );
endinterface

interface vmem_bus_if
#(parameter int W, parameter int N)
(
);
    wire [W-1:0] read_col_idx;
    wire [W-1:0] write_col_idx;
    wire we;
    logic [W-1:0] write_col[N];
    logic [W-1:0] read_col[N];

    modport master (
        input read_col,
        output read_col_idx, write_col_idx, we, write_col
    );

    modport slave (
        input read_col_idx, write_col_idx, we, write_col,
        output read_col
    );
endinterface

interface vreg_bus_if
#(parameter int W, parameter int N)
(
);
    wire we;
    logic [W-1:0] write_block[N][8];
    logic [W-1:0] read_block[N][8];

    modport master (
        input read_block,
        output we, write_block
    );

    modport slave (
        input we, write_block,
        output read_block
    );
endinterface
