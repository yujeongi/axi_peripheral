# AXI Peripheral

FPGA 시스템에서 사용할 수 있도록 AXI4-Lite 기반의 주변장치를 직접 설계한 프로젝트입니다. GPIO, UART, Timer, SPI Master를 메모리 맵 방식으로 제어하며, 별도의 SPI Slave와 GPIO용 UVM 테스트벤치를 포함합니다.

## 주요 기능

- **GPIO**: 8비트 입출력과 방향 제어
- **UART**: 송수신 데이터 및 상태 레지스터를 이용한 직렬 통신
- **Timer**: Prescaler와 Auto-Reload 값을 이용한 주기 생성 및 인터럽트 제어
- **SPI Master**: AXI4-Lite 레지스터를 통한 SPI 송수신 제어
- **SPI Slave**: SPI로 전달받은 데이터를 GPIO와 7-Segment Display에 출력
- **UVM Verification**: GPIO AXI 읽기/쓰기 동작을 검증하는 테스트 환경
- **Embedded Software**: GPIO, UART, Timer, SPI용 HAL과 Stopwatch 예제 애플리케이션

## 프로젝트 구조

```text
axi_peripheral/
├── GPIO/                 # AXI4-Lite GPIO IP
├── UART/                 # AXI4-Lite UART IP
├── TIMER/hdl/            # AXI4-Lite Timer IP
├── SPI_Master/
│   ├── hdl/              # AXI4-Lite SPI Master IP 및 제약 파일
│   └── c코드/src/        # HAL, 드라이버, 인터럽트 및 예제 애플리케이션
├── SPI_Slave/            # SPI Slave, GPIO, FND 제어 로직 및 제약 파일
└── UVM/                  # GPIO AXI UVM 테스트벤치
```

## AXI4-Lite 레지스터 맵

각 레지스터의 주소는 해당 IP에 할당된 Base Address를 기준으로 합니다.

### GPIO

| Offset | Register | 설명 |
|---:|---|---|
| `0x00` | CR | GPIO 방향/제어 레지스터 |
| `0x04` | IDR | 입력 데이터 레지스터 |
| `0x08` | ODR | 출력 데이터 레지스터 |

### Timer

| Offset | Register | 설명 |
|---:|---|---|
| `0x00` | CR | Timer enable 및 interrupt enable |
| `0x04` | PSC | Prescaler 값 |
| `0x08` | ARR | Auto-Reload 값 |
| `0x0C` | CNT | Counter 값 |

GPIO, Timer 외 주변장치의 세부 레지스터 동작은 각 AXI 인터페이스 소스와 `SPI_Master/c코드/src/HAL`의 헤더 파일에서 확인할 수 있습니다.

## 개발 환경

- Verilog / SystemVerilog
- AXI4-Lite
- AMD Xilinx Vivado
- AMD Xilinx Vitis 또는 Xilinx SDK
- UVM
- Basys 3 보드용 XDC 파일

## 사용 방법

1. Vivado 프로젝트에 사용할 주변장치의 HDL 파일을 추가합니다.
2. AXI4-Lite IP를 시스템에 연결하고 각 IP의 Base Address를 할당합니다.
3. 대상 보드에 맞는 XDC 파일을 추가한 뒤 bitstream을 생성합니다.
4. Vitis/SDK 애플리케이션에 `SPI_Master/c코드/src`의 소스를 추가합니다.
5. 생성된 `xparameters.h`의 IP 이름과 Base Address 매크로가 HAL 헤더의 설정과 일치하는지 확인합니다.
6. FPGA를 프로그래밍한 뒤 소프트웨어를 빌드하고 실행합니다.

## 예제 애플리케이션

`SPI_Master/c코드/src/main.c`는 Timer 인터럽트를 설정하고 Stopwatch 애플리케이션을 반복 실행합니다. 애플리케이션 계층은 HAL과 디바이스 드라이버를 통해 AXI 주변장치를 제어합니다.

```text
Application (StopWatch)
        ↓
Driver (Button / LED / FND)
        ↓
HAL (GPIO / UART / Timer / SPI)
        ↓
AXI4-Lite Peripheral IP
```

## 검증

`UVM/tb_gpio_axi.sv`에는 transaction, sequence, driver, monitor, scoreboard, agent, environment 및 test가 포함되어 있습니다. GPIO 출력 쓰기와 입력 읽기 시나리오를 이용해 AXI 인터페이스 동작을 검증합니다.

## 참고

- Vivado 프로젝트 파일과 block design은 포함되어 있지 않으므로 HDL 소스를 새 프로젝트에 직접 추가해야 합니다.
- XDC 파일의 핀 설정은 실제 사용하는 보드와 설계에 맞게 확인해 주세요.
- 라이선스 파일은 현재 포함되어 있지 않습니다.
