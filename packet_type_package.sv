package packet_type_package;
    typedef struct packed {
        logic real_data;
        logic [W-1:0] addr;
    } register_packet_t;
endpackage : packet_type_package
