`timescale 1ns / 1ps

`timescale 1ns / 1ps

module crc16_stream_128 (
    input  logic         clk,
    input  logic         rst_n,

    input  logic [127:0] in_data,
    input  logic         in_valid,
    input  logic         in_first,
    input  logic [4:0]   valid_bytes,

    output logic [15:0]  crc_out
);

    localparam logic [15:0] CRC_INIT = 16'hFFFF;

    // mask[143:16] = in_data[127:0]; mask[15:0] = crc_16bit
    function automatic logic [143:0] crc_mask(input int byte_count, input int bit_index);
       crc_mask = '0;

       case (byte_count * 16 + bit_index)
        0: crc_mask  = 144'h000000000000000000000000000000000001;
        1: crc_mask  = 144'h000000000000000000000000000000000002;
        2: crc_mask  = 144'h000000000000000000000000000000000004;
        3: crc_mask  = 144'h000000000000000000000000000000000008;
        4: crc_mask  = 144'h000000000000000000000000000000000010;
        5: crc_mask  = 144'h000000000000000000000000000000000020;
        6: crc_mask  = 144'h000000000000000000000000000000000040;
        7: crc_mask  = 144'h000000000000000000000000000000000080;
        8: crc_mask  = 144'h000000000000000000000000000000000100;
        9: crc_mask  = 144'h000000000000000000000000000000000200;
        10: crc_mask = 144'h000000000000000000000000000000000400;
        11: crc_mask = 144'h000000000000000000000000000000000800;
        12: crc_mask = 144'h000000000000000000000000000000001000;
        13: crc_mask = 144'h000000000000000000000000000000002000;
        14: crc_mask = 144'h000000000000000000000000000000004000;
        15: crc_mask = 144'h000000000000000000000000000000008000;
        16: crc_mask = 144'h000000000000000000000000000000110111;
        17: crc_mask = 144'h000000000000000000000000000000220222;
        18: crc_mask = 144'h000000000000000000000000000000440444;
        19: crc_mask = 144'h000000000000000000000000000000890889;
        20: crc_mask = 144'h000000000000000000000000000000021002;
        21: crc_mask = 144'h000000000000000000000000000000042004;
        22: crc_mask = 144'h000000000000000000000000000000084008;
        23: crc_mask = 144'h000000000000000000000000000000118011;
        24: crc_mask = 144'h000000000000000000000000000000230023;
        25: crc_mask = 144'h000000000000000000000000000000460046;
        26: crc_mask = 144'h0000000000000000000000000000008c008c;
        27: crc_mask = 144'h000000000000000000000000000000080008;
        28: crc_mask = 144'h000000000000000000000000000000110011;
        29: crc_mask = 144'h000000000000000000000000000000220022;
        30: crc_mask = 144'h000000000000000000000000000000440044;
        31: crc_mask = 144'h000000000000000000000000000000880088;
        32: crc_mask = 144'h000000000000000000000000000011301130;
        33: crc_mask = 144'h000000000000000000000000000022602260;
        34: crc_mask = 144'h000000000000000000000000000044c044c0;
        35: crc_mask = 144'h000000000000000000000000000089818981;
        36: crc_mask = 144'h000000000000000000000000000002330233;
        37: crc_mask = 144'h000000000000000000000000000004660466;
        38: crc_mask = 144'h000000000000000000000000000008cd08cd;
        39: crc_mask = 144'h0000000000000000000000000000119b119b;
        40: crc_mask = 144'h000000000000000000000000000023372337;
        41: crc_mask = 144'h0000000000000000000000000000466e466e;
        42: crc_mask = 144'h00000000000000000000000000008cdc8cdc;
        43: crc_mask = 144'h000000000000000000000000000008890889;
        44: crc_mask = 144'h000000000000000000000000000011131113;
        45: crc_mask = 144'h000000000000000000000000000022262226;
        46: crc_mask = 144'h0000000000000000000000000000444c444c;
        47: crc_mask = 144'h000000000000000000000000000088988898;
        48: crc_mask = 144'h000000000000000000000000001130343034;
        49: crc_mask = 144'h000000000000000000000000002260686068;
        50: crc_mask = 144'h0000000000000000000000000044c0d1c0d1;
        51: crc_mask = 144'h000000000000000000000000008981a381a3;
        52: crc_mask = 144'h000000000000000000000000000233733373;
        53: crc_mask = 144'h000000000000000000000000000466e666e6;
        54: crc_mask = 144'h0000000000000000000000000008cdcdcdcd;
        55: crc_mask = 144'h00000000000000000000000000119b9b9b9b;
        56: crc_mask = 144'h000000000000000000000000002337363736;
        57: crc_mask = 144'h00000000000000000000000000466e6d6e6d;
        58: crc_mask = 144'h000000000000000000000000008cdcdadcda;
        59: crc_mask = 144'h000000000000000000000000000889818981;
        60: crc_mask = 144'h000000000000000000000000001113031303;
        61: crc_mask = 144'h000000000000000000000000002226062606;
        62: crc_mask = 144'h00000000000000000000000000444c0d4c0d;
        63: crc_mask = 144'h0000000000000000000000000088981a981a;
        64: crc_mask = 144'h000000000000000000000000113034713471;
        65: crc_mask = 144'h000000000000000000000000226068e368e3;
        66: crc_mask = 144'h00000000000000000000000044c0d1c6d1c6;
        67: crc_mask = 144'h0000000000000000000000008981a38da38d;
        68: crc_mask = 144'h0000000000000000000000000233736b736b;
        69: crc_mask = 144'h0000000000000000000000000466e6d7e6d7;
        70: crc_mask = 144'h00000000000000000000000008cdcdaecdae;
        71: crc_mask = 144'h000000000000000000000000119b9b5d9b5d;
        72: crc_mask = 144'h000000000000000000000000233736ba36ba;
        73: crc_mask = 144'h000000000000000000000000466e6d746d74;
        74: crc_mask = 144'h0000000000000000000000008cdcdae9dae9;
        75: crc_mask = 144'h000000000000000000000000088981a381a3;
        76: crc_mask = 144'h000000000000000000000000111303470347;
        77: crc_mask = 144'h0000000000000000000000002226068e068e;
        78: crc_mask = 144'h000000000000000000000000444c0d1c0d1c;
        79: crc_mask = 144'h00000000000000000000000088981a381a38;
        80: crc_mask = 144'h000000000000000000000011303471a071a0;
        81: crc_mask = 144'h0000000000000000000000226068e340e340;
        82: crc_mask = 144'h000000000000000000000044c0d1c681c681;
        83: crc_mask = 144'h00000000000000000000008981a38d028d02;
        84: crc_mask = 144'h00000000000000000000000233736ba46ba4;
        85: crc_mask = 144'h00000000000000000000000466e6d748d748;
        86: crc_mask = 144'h000000000000000000000008cdcdae91ae91;
        87: crc_mask = 144'h0000000000000000000000119b9b5d225d22;
        88: crc_mask = 144'h0000000000000000000000233736ba45ba45;
        89: crc_mask = 144'h0000000000000000000000466e6d748b748b;
        90: crc_mask = 144'h00000000000000000000008cdcdae916e916;
        91: crc_mask = 144'h0000000000000000000000088981a38da38d;
        92: crc_mask = 144'h0000000000000000000000111303471a471a;
        93: crc_mask = 144'h00000000000000000000002226068e348e34;
        94: crc_mask = 144'h0000000000000000000000444c0d1c681c68;
        95: crc_mask = 144'h000000000000000000000088981a38d038d0;
        96: crc_mask = 144'h0000000000000000000011303471a041a041;
        97: crc_mask = 144'h00000000000000000000226068e340834083;
        98: crc_mask = 144'h0000000000000000000044c0d1c681068106;
        99: crc_mask = 144'h000000000000000000008981a38d020d020d;
        100: crc_mask = 144'h000000000000000000000233736ba45aa45a;
        101: crc_mask = 144'h000000000000000000000466e6d748b548b5;
        102: crc_mask = 144'h0000000000000000000008cdcdae916a916a;
        103: crc_mask = 144'h00000000000000000000119b9b5d22d422d4;
        104: crc_mask = 144'h00000000000000000000233736ba45a845a8;
        105: crc_mask = 144'h00000000000000000000466e6d748b508b50;
        106: crc_mask = 144'h000000000000000000008cdcdae916a116a1;
        107: crc_mask = 144'h00000000000000000000088981a38d028d02;
        108: crc_mask = 144'h00000000000000000000111303471a041a04;
        109: crc_mask = 144'h000000000000000000002226068e34083408;
        110: crc_mask = 144'h00000000000000000000444c0d1c68106810;
        111: crc_mask = 144'h0000000000000000000088981a38d020d020;
        112: crc_mask = 144'h00000000000000000011303471a041b341b3;
        113: crc_mask = 144'h000000000000000000226068e34083668366;
        114: crc_mask = 144'h00000000000000000044c0d1c68106cd06cd;
        115: crc_mask = 144'h0000000000000000008981a38d020d9a0d9a;
        116: crc_mask = 144'h0000000000000000000233736ba45a875a87;
        117: crc_mask = 144'h0000000000000000000466e6d748b50eb50e;
        118: crc_mask = 144'h00000000000000000008cdcdae916a1d6a1d;
        119: crc_mask = 144'h000000000000000000119b9b5d22d43bd43b;
        120: crc_mask = 144'h000000000000000000233736ba45a877a877;
        121: crc_mask = 144'h000000000000000000466e6d748b50ef50ef;
        122: crc_mask = 144'h0000000000000000008cdcdae916a1dfa1df;
        123: crc_mask = 144'h000000000000000000088981a38d020d020d;
        124: crc_mask = 144'h000000000000000000111303471a041b041b;
        125: crc_mask = 144'h0000000000000000002226068e3408360836;
        126: crc_mask = 144'h000000000000000000444c0d1c68106c106c;
        127: crc_mask = 144'h00000000000000000088981a38d020d920d9;
        128: crc_mask = 144'h000000000000000011303471a041b343b343;
        129: crc_mask = 144'h0000000000000000226068e3408366876687;
        130: crc_mask = 144'h000000000000000044c0d1c68106cd0fcd0f;
        131: crc_mask = 144'h00000000000000008981a38d020d9a1f9a1f;
        132: crc_mask = 144'h00000000000000000233736ba45a877d877d;
        133: crc_mask = 144'h00000000000000000466e6d748b50efb0efb;
        134: crc_mask = 144'h000000000000000008cdcdae916a1df61df6;
        135: crc_mask = 144'h0000000000000000119b9b5d22d43bed3bed;
        136: crc_mask = 144'h0000000000000000233736ba45a877db77db;
        137: crc_mask = 144'h0000000000000000466e6d748b50efb6efb6;
        138: crc_mask = 144'h00000000000000008cdcdae916a1df6cdf6c;
        139: crc_mask = 144'h0000000000000000088981a38d020d9a0d9a;
        140: crc_mask = 144'h0000000000000000111303471a041b341b34;
        141: crc_mask = 144'h00000000000000002226068e340836683668;
        142: crc_mask = 144'h0000000000000000444c0d1c68106cd06cd0;
        143: crc_mask = 144'h000000000000000088981a38d020d9a1d9a1;
        144: crc_mask = 144'h0000000000000011303471a041b343e543e5;
        145: crc_mask = 144'h00000000000000226068e340836687ca87ca;
        146: crc_mask = 144'h0000000000000044c0d1c68106cd0f950f95;
        147: crc_mask = 144'h000000000000008981a38d020d9a1f2b1f2b;
        148: crc_mask = 144'h000000000000000233736ba45a877db37db3;
        149: crc_mask = 144'h000000000000000466e6d748b50efb67fb67;
        150: crc_mask = 144'h0000000000000008cdcdae916a1df6cff6cf;
        151: crc_mask = 144'h00000000000000119b9b5d22d43bed9fed9f;
        152: crc_mask = 144'h00000000000000233736ba45a877db3fdb3f;
        153: crc_mask = 144'h00000000000000466e6d748b50efb67eb67e;
        154: crc_mask = 144'h000000000000008cdcdae916a1df6cfd6cfd;
        155: crc_mask = 144'h00000000000000088981a38d020d9a1f9a1f;
        156: crc_mask = 144'h00000000000000111303471a041b343e343e;
        157: crc_mask = 144'h000000000000002226068e340836687c687c;
        158: crc_mask = 144'h00000000000000444c0d1c68106cd0f9d0f9;
        159: crc_mask = 144'h0000000000000088981a38d020d9a1f2a1f2;
        160: crc_mask = 144'h00000000000011303471a041b343e569e569;
        161: crc_mask = 144'h000000000000226068e340836687cad3cad3;
        162: crc_mask = 144'h00000000000044c0d1c68106cd0f95a795a7;
        163: crc_mask = 144'h0000000000008981a38d020d9a1f2b4e2b4e;
        164: crc_mask = 144'h0000000000000233736ba45a877db3f4b3f4;
        165: crc_mask = 144'h0000000000000466e6d748b50efb67e967e9;
        166: crc_mask = 144'h00000000000008cdcdae916a1df6cfd2cfd2;
        167: crc_mask = 144'h000000000000119b9b5d22d43bed9fa49fa4;
        168: crc_mask = 144'h000000000000233736ba45a877db3f483f48;
        169: crc_mask = 144'h000000000000466e6d748b50efb67e907e90;
        170: crc_mask = 144'h0000000000008cdcdae916a1df6cfd21fd21;
        171: crc_mask = 144'h000000000000088981a38d020d9a1f2b1f2b;
        172: crc_mask = 144'h000000000000111303471a041b343e563e56;
        173: crc_mask = 144'h0000000000002226068e340836687cad7cad;
        174: crc_mask = 144'h000000000000444c0d1c68106cd0f95af95a;
        175: crc_mask = 144'h00000000000088981a38d020d9a1f2b4f2b4;
        176: crc_mask = 144'h000000000011303471a041b343e569d569d5;
        177: crc_mask = 144'h0000000000226068e340836687cad3aad3aa;
        178: crc_mask = 144'h000000000044c0d1c68106cd0f95a754a754;
        179: crc_mask = 144'h00000000008981a38d020d9a1f2b4ea84ea8;
        180: crc_mask = 144'h00000000000233736ba45a877db3f485f485;
        181: crc_mask = 144'h00000000000466e6d748b50efb67e90ae90a;
        182: crc_mask = 144'h000000000008cdcdae916a1df6cfd214d214;
        183: crc_mask = 144'h0000000000119b9b5d22d43bed9fa429a429;
        184: crc_mask = 144'h0000000000233736ba45a877db3f48534853;
        185: crc_mask = 144'h0000000000466e6d748b50efb67e90a690a6;
        186: crc_mask = 144'h00000000008cdcdae916a1df6cfd214d214d;
        187: crc_mask = 144'h0000000000088981a38d020d9a1f2b4e2b4e;
        188: crc_mask = 144'h0000000000111303471a041b343e569d569d;
        189: crc_mask = 144'h00000000002226068e340836687cad3aad3a;
        190: crc_mask = 144'h0000000000444c0d1c68106cd0f95a755a75;
        191: crc_mask = 144'h000000000088981a38d020d9a1f2b4eab4ea;
        192: crc_mask = 144'h0000000011303471a041b343e569d503d503;
        193: crc_mask = 144'h00000000226068e340836687cad3aa06aa06;
        194: crc_mask = 144'h0000000044c0d1c68106cd0f95a7540d540d;
        195: crc_mask = 144'h000000008981a38d020d9a1f2b4ea81aa81a;
        196: crc_mask = 144'h000000000233736ba45a877db3f485378537;
        197: crc_mask = 144'h000000000466e6d748b50efb67e90a6e0a6e;
        198: crc_mask = 144'h0000000008cdcdae916a1df6cfd214dd14dd;
        199: crc_mask = 144'h00000000119b9b5d22d43bed9fa429ba29ba;
        200: crc_mask = 144'h00000000233736ba45a877db3f4853755375;
        201: crc_mask = 144'h00000000466e6d748b50efb67e90a6eaa6ea;
        202: crc_mask = 144'h000000008cdcdae916a1df6cfd214dd54dd5;
        203: crc_mask = 144'h00000000088981a38d020d9a1f2b4ea84ea8;
        204: crc_mask = 144'h00000000111303471a041b343e569d509d50;
        205: crc_mask = 144'h000000002226068e340836687cad3aa03aa0;
        206: crc_mask = 144'h00000000444c0d1c68106cd0f95a75407540;
        207: crc_mask = 144'h0000000088981a38d020d9a1f2b4ea81ea81;
        208: crc_mask = 144'h00000011303471a041b343e569d503410341;
        209: crc_mask = 144'h000000226068e340836687cad3aa06820682;
        210: crc_mask = 144'h00000044c0d1c68106cd0f95a7540d050d05;
        211: crc_mask = 144'h0000008981a38d020d9a1f2b4ea81a0b1a0b;
        212: crc_mask = 144'h0000000233736ba45a877db3f48537563756;
        213: crc_mask = 144'h0000000466e6d748b50efb67e90a6ead6ead;
        214: crc_mask = 144'h00000008cdcdae916a1df6cfd214dd5add5a;
        215: crc_mask = 144'h000000119b9b5d22d43bed9fa429bab5bab5;
        216: crc_mask = 144'h000000233736ba45a877db3f4853756b756b;
        217: crc_mask = 144'h000000466e6d748b50efb67e90a6ead6ead6;
        218: crc_mask = 144'h0000008cdcdae916a1df6cfd214dd5add5ad;
        219: crc_mask = 144'h000000088981a38d020d9a1f2b4ea81aa81a;
        220: crc_mask = 144'h000000111303471a041b343e569d50345034;
        221: crc_mask = 144'h0000002226068e340836687cad3aa068a068;
        222: crc_mask = 144'h000000444c0d1c68106cd0f95a7540d040d0;
        223: crc_mask = 144'h00000088981a38d020d9a1f2b4ea81a081a0;
        224: crc_mask = 144'h000011303471a041b343e569d503417c417c;
        225: crc_mask = 144'h0000226068e340836687cad3aa0682f982f9;
        226: crc_mask = 144'h000044c0d1c68106cd0f95a7540d05f205f2;
        227: crc_mask = 144'h00008981a38d020d9a1f2b4ea81a0be50be5;
        228: crc_mask = 144'h00000233736ba45a877db3f4853756b656b6;
        229: crc_mask = 144'h00000466e6d748b50efb67e90a6ead6dad6d;
        230: crc_mask = 144'h000008cdcdae916a1df6cfd214dd5adb5adb;
        231: crc_mask = 144'h0000119b9b5d22d43bed9fa429bab5b7b5b7;
        232: crc_mask = 144'h0000233736ba45a877db3f4853756b6e6b6e;
        233: crc_mask = 144'h0000466e6d748b50efb67e90a6ead6ddd6dd;
        234: crc_mask = 144'h00008cdcdae916a1df6cfd214dd5adbbadbb;
        235: crc_mask = 144'h0000088981a38d020d9a1f2b4ea81a0b1a0b;
        236: crc_mask = 144'h0000111303471a041b343e569d5034173417;
        237: crc_mask = 144'h00002226068e340836687cad3aa0682f682f;
        238: crc_mask = 144'h0000444c0d1c68106cd0f95a7540d05fd05f;
        239: crc_mask = 144'h000088981a38d020d9a1f2b4ea81a0bea0be;
        240: crc_mask = 144'h0011303471a041b343e569d503417ca47ca4;
        241: crc_mask = 144'h00226068e340836687cad3aa0682f949f949;
        242: crc_mask = 144'h0044c0d1c68106cd0f95a7540d05f292f292;
        243: crc_mask = 144'h008981a38d020d9a1f2b4ea81a0be525e525;
        244: crc_mask = 144'h000233736ba45a877db3f4853756b6eeb6ee;
        245: crc_mask = 144'h000466e6d748b50efb67e90a6ead6ddd6ddd;
        246: crc_mask = 144'h0008cdcdae916a1df6cfd214dd5adbbadbba;
        247: crc_mask = 144'h00119b9b5d22d43bed9fa429bab5b774b774;
        248: crc_mask = 144'h00233736ba45a877db3f4853756b6ee86ee8;
        249: crc_mask = 144'h00466e6d748b50efb67e90a6ead6ddd0ddd0;
        250: crc_mask = 144'h008cdcdae916a1df6cfd214dd5adbba0bba0;
        251: crc_mask = 144'h00088981a38d020d9a1f2b4ea81a0be50be5;
        252: crc_mask = 144'h00111303471a041b343e569d503417ca17ca;
        253: crc_mask = 144'h002226068e340836687cad3aa0682f942f94;
        254: crc_mask = 144'h00444c0d1c68106cd0f95a7540d05f295f29;
        255: crc_mask = 144'h0088981a38d020d9a1f2b4ea81a0be52be52;
        256: crc_mask = 144'h11303471a041b343e569d503417ca4a2a4a2;
        257: crc_mask = 144'h226068e340836687cad3aa0682f949444944;
        258: crc_mask = 144'h44c0d1c68106cd0f95a7540d05f292889288;
        259: crc_mask = 144'h8981a38d020d9a1f2b4ea81a0be525102510;
        260: crc_mask = 144'h0233736ba45a877db3f4853756b6ee83ee83;
        261: crc_mask = 144'h0466e6d748b50efb67e90a6ead6ddd06dd06;
        262: crc_mask = 144'h08cdcdae916a1df6cfd214dd5adbba0cba0c;
        263: crc_mask = 144'h119b9b5d22d43bed9fa429bab5b774187418;
        264: crc_mask = 144'h233736ba45a877db3f4853756b6ee830e830;
        265: crc_mask = 144'h466e6d748b50efb67e90a6ead6ddd061d061;
        266: crc_mask = 144'h8cdcdae916a1df6cfd214dd5adbba0c3a0c3;
        267: crc_mask = 144'h088981a38d020d9a1f2b4ea81a0be525e525;
        268: crc_mask = 144'h111303471a041b343e569d503417ca4aca4a;
        269: crc_mask = 144'h2226068e340836687cad3aa0682f94949494;
        270: crc_mask = 144'h444c0d1c68106cd0f95a7540d05f29282928;
        271: crc_mask = 144'h88981a38d020d9a1f2b4ea81a0be52515251;
      endcase
    endfunction

    // Each mask maps {in_data, seed} to one CRC output bit.
    // crc_mask is evaluated at elaboration for these constant arguments.
    logic [15:0] data_term [0:16];
    logic [15:0] history_term [0:16];
    logic [15:0] init_term [0:16];

    for (genvar n = 0; n <= 16; n++) begin : g_length
        for (genvar k = 0; k < 16; k++) begin : g_output
            localparam logic [143:0] MASK               = crc_mask(n, k);

            assign                   data_term[n][k]    = ^(in_data & MASK[143:16]);
            assign                   history_term[n][k] = ^(crc_out & MASK[15:0]);
            assign                   init_term[n][k]    = ^(CRC_INIT & MASK[15:0]);
        end
    end

    logic [15:0] data_d, history_d, init_d;
    logic [15:0] data_q, history_q, init_q;
    logic        first_q;

    always_comb begin
        case (valid_bytes)
            5'd0 : {data_d, history_d, init_d} = {data_term[0] , history_term[0] , init_term[0]};
            5'd1 : {data_d, history_d, init_d} = {data_term[1] , history_term[1] , init_term[1]};
            5'd2 : {data_d, history_d, init_d} = {data_term[2] , history_term[2] , init_term[2]};
            5'd3 : {data_d, history_d, init_d} = {data_term[3] , history_term[3] , init_term[3]};
            5'd4 : {data_d, history_d, init_d} = {data_term[4] , history_term[4] , init_term[4]};
            5'd5 : {data_d, history_d, init_d} = {data_term[5] , history_term[5] , init_term[5]};
            5'd6 : {data_d, history_d, init_d} = {data_term[6] , history_term[6] , init_term[6]};
            5'd7 : {data_d, history_d, init_d} = {data_term[7] , history_term[7] , init_term[7]};
            5'd8 : {data_d, history_d, init_d} = {data_term[8] , history_term[8] , init_term[8]};
            5'd9 : {data_d, history_d, init_d} = {data_term[9] , history_term[9] , init_term[9]};
            5'd10: {data_d, history_d, init_d} = {data_term[10], history_term[10], init_term[10]};
            5'd11: {data_d, history_d, init_d} = {data_term[11], history_term[11], init_term[11]};
            5'd12: {data_d, history_d, init_d} = {data_term[12], history_term[12], init_term[12]};
            5'd13: {data_d, history_d, init_d} = {data_term[13], history_term[13], init_term[13]};
            5'd14: {data_d, history_d, init_d} = {data_term[14], history_term[14], init_term[14]};
            5'd15: {data_d, history_d, init_d} = {data_term[15], history_term[15], init_term[15]};
            5'd16: {data_d, history_d, init_d} = {data_term[16], history_term[16], init_term[16]};
            default: begin
                // Saturate known counts above 16. Unknown counts process zero bytes.
                if (valid_bytes > 5'd16)
                    {data_d, history_d, init_d} = {data_term[16], history_term[16], init_term[16]};
                else
                    {data_d, history_d, init_d} = {data_term[0], history_term[0], init_term[0]};
            end
        endcase
    end

    // Register the three terms together to keep the original beat latency.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            first_q   <= 1'b1;
            data_q    <= '0;
            history_q <= '0;
            init_q    <= CRC_INIT;
        end else if (in_valid) begin
            first_q   <= in_first;
            data_q    <= data_d;
            history_q <= history_d;
            init_q    <= init_d;
        end
    end

    assign crc_out = data_q ^ (first_q ? init_q : history_q);

endmodule


//module crc16_stream_128 (
//    input  logic         clk,
//    input  logic         rst_n,

//    input  logic [127:0] in_data,
//    input  logic         in_valid,

//    // Packet control
//    input  logic         in_first,

//    // Number of valid bytes: 0 to 16
//    input  logic [4:0]   valid_bytes,

//    output logic [15:0]  crc_out
//);

//    localparam logic [15:0] CRC_INIT = 16'hFFFF;
//    localparam logic [15:0] CRC_POLY = 16'h8408;

//    logic [15:0] crc_reg;
//    logic [15:0] crc_base;
//    logic [15:0] crc_next;

//    // -------------------------------------------
//    // CRC-16 calculation function
//    // LSB-first, reflected polynomial 0x8408
//    // -------------------------------------------
//    function automatic logic [15:0] calc_crc16 (
//        input logic [15:0]  crc_in,
//        input logic [127:0] data_in,
//        input logic [4:0]   byte_count // from 0 to 16
//    );
//        logic [15:0] crc;

//        crc = crc_in;

//        for (int b = 0; b < 16; b++) begin
//            if (b < int'(byte_count)) begin

//                for (int i = 0; i < 8; i++) begin
//                    if (crc[0] ^ data_in[b*8+i])
//                        crc = (crc >> 1) ^ CRC_POLY;
//                    else
//                        crc = crc >> 1;
//                end

//            end
//        end

//        return crc;
//    endfunction

//    // -------------------------------------------
//    // CRC initialization selection
//    // -------------------------------------------
//    assign crc_base =
//        in_first ? CRC_INIT : crc_reg;

//    // -------------------------------------------
//    // Combinational CRC calculation
//    // -------------------------------------------
//    assign crc_next =
//        calc_crc16(crc_base, in_data, valid_bytes);

//    // -------------------------------------------
//    // Sequential CRC register
//    // -------------------------------------------
//    always_ff @(posedge clk or negedge rst_n) begin
//        if (!rst_n) begin
//            crc_reg       <= CRC_INIT;
//        end
//        else begin
//            if (in_valid) begin
//               // Update accumulated CRC every beat
//               crc_reg <= crc_next;
//            end
//        end
//    end
    
//    assign crc_out  = crc_reg;

//endmodule
