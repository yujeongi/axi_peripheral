`timescale 1ns / 1ps
import uvm_pkg::*;
`include "uvm_macros.svh"

//========================================
// AXI4-Lite Transaction
//========================================
class axi_transaction extends uvm_sequence_item;
    `uvm_object_utils(axi_transaction)

    typedef enum {WRITE, READ} axi_kind_e;
    rand axi_kind_e   kind;
    rand logic [3:0]  addr;
    rand logic [31:0] data;
    rand logic [3:0]  wstrb;
         logic [31:0] rdata;

    function new(string name = "axi_transaction");
        super.new(name);
        wstrb = 4'hf; // 4byte
    endfunction

    constraint addr_c { addr inside {4'h0, 4'h4, 4'h8, 4'hc}; }
    constraint data_c { data[31:8] == 24'h0; }
endclass

//========================================
// Sequencer
//========================================
class axi_sequencer extends uvm_sequencer #(axi_transaction);
    `uvm_component_utils(axi_sequencer)
    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction
endclass

//========================================
// Driver
//========================================
class axi_driver extends uvm_driver #(axi_transaction);
    `uvm_component_utils(axi_driver)
    virtual gpio_axi_if vif;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        if (!uvm_config_db #(virtual gpio_axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("NO_VIF", "virtual interface not found")
    endfunction

    task run_phase(uvm_phase phase);
        axi_transaction tr;
        vif.awvalid <= 0; vif.wvalid <= 0; vif.bready <= 1;
        vif.arvalid <= 0; vif.rready <= 1;
        vif.awprot  <= 0; vif.arprot <= 0;
        @(posedge vif.clk);
        forever begin
            seq_item_port.get_next_item(tr);
            if (tr.kind == axi_transaction::WRITE)
                do_write(tr);
            else
                do_read(tr);
            seq_item_port.item_done();
        end
    endtask

    task do_write(axi_transaction tr);
        @(posedge vif.clk);
        vif.awaddr  <= tr.addr;
        vif.awvalid <= 1;
        vif.wdata   <= tr.data;
        vif.wstrb   <= tr.wstrb;
        vif.wvalid  <= 1;
        @(posedge vif.clk);
        wait(vif.awready & vif.wready);
        @(posedge vif.clk);
        vif.awvalid <= 0;
        vif.wvalid  <= 0;
        wait(vif.bvalid);
        @(posedge vif.clk);
    endtask

    task do_read(axi_transaction tr);
        @(posedge vif.clk);
        vif.araddr  <= tr.addr;
        vif.arvalid <= 1;
        @(posedge vif.clk);
        wait(vif.arready);
        @(posedge vif.clk);
        vif.arvalid <= 0;
        wait(vif.rvalid);
        tr.rdata = vif.rdata;
        @(posedge vif.clk);
    endtask
endclass

//========================================
// Monitor
//========================================
class axi_monitor extends uvm_monitor;
    `uvm_component_utils(axi_monitor)
    virtual gpio_axi_if vif;
    uvm_analysis_port #(axi_transaction) ap;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        ap = new("ap", this);
        if (!uvm_config_db #(virtual gpio_axi_if)::get(this, "", "vif", vif))
            `uvm_fatal("NO_VIF", "virtual interface not found")
    endfunction

    task run_phase(uvm_phase phase);
        axi_transaction tr;
        forever begin
            @(posedge vif.clk);
            if (vif.awvalid & vif.awready) begin
                tr = axi_transaction::type_id::create("tr");
                tr.kind = axi_transaction::WRITE;
                tr.addr = vif.awaddr;
                tr.data = vif.wdata;
                ap.write(tr);
            end
            if (vif.rvalid & vif.rready) begin
                tr = axi_transaction::type_id::create("tr");
                tr.kind = axi_transaction::READ;
                tr.addr = vif.araddr;  // 현재 읽기 주소
                tr.rdata = vif.rdata;
                ap.write(tr);
            end
        end
    endtask
endclass

//========================================
// Covergroup: ODR 값 레벨
//========================================
covergroup odr_val_cg with function sample(logic [7:0] val);

    cp_odr: coverpoint val {
        bins zero     = {8'h00};          // 전체 0
        bins all_ones = {8'hFF};          // 전체 1
        bins low      = {[8'h01:8'h7F]};  // 하위 절반
        bins high     = {[8'h80:8'hFE]};  // 상위 절반
    }

endgroup

//========================================
// Scoreboard에 커버그룹 통합
//========================================
class axi_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(axi_scoreboard)

    uvm_analysis_imp #(axi_transaction, axi_scoreboard) analysis_export;

    logic [7:0] exp_cr  = 8'h00;
    logic [7:0] exp_odr = 8'h00;

    int pass_cnt = 0;
    int fail_cnt = 0;

    // 커버그룹 인스턴스
    odr_val_cg   odr_cg;

    function new(string name, uvm_component parent);
        super.new(name, parent);
        // 커버그룹 생성 (new 안에서 생성해야 함)
        odr_cg   = new();
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        analysis_export = new("analysis_export", this);
    endfunction

    function void write(axi_transaction tr);
        if (tr.kind == axi_transaction::WRITE) begin
            case (tr.addr)
                4'h0: begin
                    exp_cr = tr.data[7:0];
                    pass_cnt++;
                end
                4'h8: begin
                    exp_odr = tr.data[7:0];
                    odr_cg.sample(exp_odr); // ODR 쓸 때마다 값 커버리지 샘플
                    pass_cnt++;
                end
                default: pass_cnt++;
            endcase
        end else begin
            case (tr.addr)
                4'h0: begin
                    if (tr.rdata[7:0] === exp_cr) begin
                        `uvm_info("SB", $sformatf("PASS: CR  read=0x%0h exp=0x%0h", tr.rdata[7:0], exp_cr), UVM_MEDIUM)
                        pass_cnt++;
                    end else begin
                        `uvm_error("SB", $sformatf("FAIL: CR  read=0x%0h exp=0x%0h", tr.rdata[7:0], exp_cr))
                        fail_cnt++;
                    end
                end
                4'h8: begin
                    if (tr.rdata[7:0] === exp_odr) begin
                        `uvm_info("SB", $sformatf("PASS: ODR read=0x%0h exp=0x%0h", tr.rdata[7:0], exp_odr), UVM_MEDIUM)
                        pass_cnt++;
                    end else begin
                        `uvm_error("SB", $sformatf("FAIL: ODR read=0x%0h exp=0x%0h", tr.rdata[7:0], exp_odr))
                        fail_cnt++;
                    end
                end
                4'h4: begin
                    if (exp_cr == 8'h00) begin
                        if (tr.rdata[7:0] === 8'h55) begin
                            `uvm_info("SB", $sformatf("PASS: IDR read=0x%0h (input mode)", tr.rdata[7:0]), UVM_MEDIUM)
                            pass_cnt++;
                        end else begin
                            `uvm_error("SB", $sformatf("FAIL: IDR read=0x%0h exp=0x55", tr.rdata[7:0]))
                            fail_cnt++;
                        end
                    end else begin
                        `uvm_info("SB", $sformatf("IDR read=0x%0h (output mode, skip)", tr.rdata[7:0]), UVM_HIGH)
                        pass_cnt++;
                    end
                end
                default: pass_cnt++;
            endcase
        end
    endfunction

    function void report_phase(uvm_phase phase);
        // 커버리지 결과 출력
        `uvm_info("COV", $sformatf("ODR value coverage   : %.1f%%", odr_cg.get_coverage()),   UVM_NONE)

        if (fail_cnt == 0) begin
            `uvm_info("SB", "===================================", UVM_NONE)
            `uvm_info("SB", "ALL PASS", UVM_NONE)
            `uvm_info("SB", $sformatf("TOTAL : %0d", pass_cnt+fail_cnt), UVM_NONE)
            `uvm_info("SB", $sformatf("PASS  : %0d", pass_cnt), UVM_NONE)
            `uvm_info("SB", $sformatf("FAIL  : %0d", fail_cnt), UVM_NONE)
            `uvm_info("SB", "===================================", UVM_NONE)
        end else begin
            `uvm_error("SB", $sformatf("RESULT: PASS=%0d FAIL=%0d", pass_cnt, fail_cnt))
        end
    endfunction
endclass

//========================================
// Agent
//========================================
class axi_agent extends uvm_agent;
    `uvm_component_utils(axi_agent)
    axi_sequencer sequencer;
    axi_driver    driver;
    axi_monitor   monitor;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        sequencer = axi_sequencer::type_id::create("sequencer", this);
        driver    = axi_driver::type_id::create("driver", this);
        monitor   = axi_monitor::type_id::create("monitor", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        driver.seq_item_port.connect(sequencer.seq_item_export);
    endfunction
endclass

//========================================
// Environment
//========================================
class gpio_env extends uvm_env;
    `uvm_component_utils(gpio_env)
    axi_agent      agent;
    axi_scoreboard scoreboard;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        agent      = axi_agent::type_id::create("agent", this);
        scoreboard = axi_scoreboard::type_id::create("scoreboard", this);
    endfunction

    function void connect_phase(uvm_phase phase);
        agent.monitor.ap.connect(scoreboard.analysis_export);
    endfunction
endclass

//========================================
// Sequences
//========================================

// Output 모드: CR=0xFF, ODR=rand → io_port 확인
class gpio_output_seq extends uvm_sequence #(axi_transaction);
    `uvm_object_utils(gpio_output_seq)
    rand logic [7:0] odr_val;

    function new(string name = "gpio_output_seq");
        super.new(name);
    endfunction

    task body();
        axi_transaction tr;

        // CR = 0xFF
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::WRITE;
        tr.addr = 4'h0;
        tr.data = 32'hFF;
        finish_item(tr);

        // ODR = rand
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::WRITE;
        tr.addr = 4'h8;
        tr.data = {24'h0, odr_val};
        finish_item(tr);

        // CR 읽기 검증
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::READ;
        tr.addr = 4'h0;
        finish_item(tr);

        // ODR 읽기 검증
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::READ;
        tr.addr = 4'h8;
        finish_item(tr);
    endtask
endclass

// Input 모드: CR=0x00 → IDR=0x55 확인
class gpio_input_seq extends uvm_sequence #(axi_transaction);
    `uvm_object_utils(gpio_input_seq)

    function new(string name = "gpio_input_seq");
        super.new(name);
    endfunction

    task body();
        axi_transaction tr;

        // CR = 0x00
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::WRITE;
        tr.addr = 4'h0;
        tr.data = 32'h00;
        finish_item(tr);

        // IDR 읽기 검증
        tr = axi_transaction::type_id::create("tr");
        start_item(tr);
        tr.kind = axi_transaction::READ;
        tr.addr = 4'h4;
        finish_item(tr);
    endtask
endclass

//========================================
// Test - 100번 랜덤 반복
//========================================
class gpio_test extends uvm_test;
    `uvm_component_utils(gpio_test)
    gpio_env env;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

    function void build_phase(uvm_phase phase);
        super.build_phase(phase);
        env = gpio_env::type_id::create("env", this);
    endfunction

    task run_phase(uvm_phase phase);
        gpio_output_seq out_seq;
        gpio_input_seq  in_seq;
        int iter = 100;

        phase.raise_objection(this);
        `uvm_info("TEST", $sformatf("=== GPIO 100회 랜덤 테스트 시작 ==="), UVM_NONE)

        repeat(iter) begin
            // Output 모드 랜덤 테스트
            out_seq = gpio_output_seq::type_id::create("out_seq");
            assert(out_seq.randomize()) else `uvm_fatal("RAND", "randomize failed")
            out_seq.start(env.agent.sequencer);
            #20;

            // Input 모드 테스트
            in_seq = gpio_input_seq::type_id::create("in_seq");
            in_seq.start(env.agent.sequencer);
            #20;
        end

        `uvm_info("TEST", "=== 100회 테스트 완료 ===", UVM_NONE)
        phase.drop_objection(this);
    endtask
endclass

//========================================
// Interface
//========================================
interface gpio_axi_if (input logic clk, input logic rst_n);
    logic [3:0]  awaddr;
    logic [2:0]  awprot;
    logic        awvalid;
    logic        awready;
    logic [31:0] wdata;
    logic [3:0]  wstrb;
    logic        wvalid;
    logic        wready;
    logic [1:0]  bresp;
    logic        bvalid;
    logic        bready;
    logic [3:0]  araddr;
    logic [2:0]  arprot;
    logic        arvalid;
    logic        arready;
    logic [31:0] rdata;
    logic [1:0]  rresp;
    logic        rvalid;
    logic        rready;
    wire  [7:0]  io_port;
endinterface

//========================================
// Testbench Top
//========================================
module tb_gpio_axi;

    logic clk;
    logic rst_n;

    initial clk = 0;
    always #5 clk = ~clk;

    gpio_axi_if axi_if(.clk(clk), .rst_n(rst_n));

    // io_port 외부 입력 (input 모드 테스트용 0x55 고정)
    logic [7:0] io_port_ext = 8'h55;
    assign axi_if.io_port = io_port_ext;

    gpio_v1_0 #(
        .C_S00_AXI_DATA_WIDTH(32),
        .C_S00_AXI_ADDR_WIDTH(4)
    ) dut (
        .io_port          (axi_if.io_port),
        .s00_axi_aclk     (clk),
        .s00_axi_aresetn  (rst_n),
        .s00_axi_awaddr   (axi_if.awaddr),
        .s00_axi_awprot   (axi_if.awprot),
        .s00_axi_awvalid  (axi_if.awvalid),
        .s00_axi_awready  (axi_if.awready),
        .s00_axi_wdata    (axi_if.wdata),
        .s00_axi_wstrb    (axi_if.wstrb),
        .s00_axi_wvalid   (axi_if.wvalid),
        .s00_axi_wready   (axi_if.wready),
        .s00_axi_bresp    (axi_if.bresp),
        .s00_axi_bvalid   (axi_if.bvalid),
        .s00_axi_bready   (axi_if.bready),
        .s00_axi_araddr   (axi_if.araddr),
        .s00_axi_arprot   (axi_if.arprot),
        .s00_axi_arvalid  (axi_if.arvalid),
        .s00_axi_arready  (axi_if.arready),
        .s00_axi_rdata    (axi_if.rdata),
        .s00_axi_rresp    (axi_if.rresp),
        .s00_axi_rvalid   (axi_if.rvalid),
        .s00_axi_rready   (axi_if.rready)
    );

    // 리셋
    initial begin
        rst_n = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
    end

    initial begin
        uvm_config_db #(virtual gpio_axi_if)::set(null, "uvm_test_top.*", "vif", axi_if);
        run_test("gpio_test");
    end

endmodule