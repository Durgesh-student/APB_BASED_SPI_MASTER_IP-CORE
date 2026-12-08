# APB-Based SPI Master IP Core

## 1. Project Overview

The **APB-Based SPI Master IP Core** is a Verilog-based hardware design that enables communication between a processor and external SPI peripheral devices using the AMBA APB protocol.

The APB interface allows the CPU to configure the SPI controller, select the communication mode, configure the baud rate, and write or read data through internal SPI registers.

The SPI Master converts parallel data received from the APB interface into serial data and transmits it to an external SPI peripheral through the MOSI signal. Similarly, it receives serial data through the MISO signal and converts it into parallel data for the CPU.

### Key Features

- AMBA APB slave interface.
- SPI Master communication.
- Configurable CPOL and CPHA.
- MSB-first and LSB-first data transmission.
- Programmable SPI baud-rate generation.
- SPI transmit and receive functionality.
- SPI control and status registers.
- Slave-select control.
- SPI interrupt request generation.
- RTL simulation and synthesis analysis.

---

## 2. System Architecture

The system-level data path is:

```text
                  CPU / Processor
                        |
                        |
               AMBA AXI Interconnect
                        |
                        |
                AXI-to-APB Bridge
                        |
                        |
                  AMBA APB Bus
                        |
                        |
                APB-Based SPI Master
                  IP Core
                        |
           +------------+------------+
           |            |            |
           |            |            |
       APB Slave   Baud Rate    SPI Control
       Interface   Generator    & Slave Select
           |            |            |
           |            |            |
           +------- Shift Register --+
                        |
                        |
                 SPI Interface
                        |
          +-------------+-------------+
          |             |             |
         SCLK          MOSI           MISO
          |             |             |
          +-------------+-------------+
                        |
                SPI Peripheral
          (Flash / Sensor / ADC / DAC /
                  OLED Display)
```

**Note:** The current `SPI_TOP` RTL exposes an APB slave interface. The AXI Interconnect and AXI-to-APB Bridge represent the upstream system integration path when the IP is connected to an AXI-based processor system.

---

## 3. Complete Data Transaction: CPU to SPI Peripheral

The communication process can be understood in the following stages.

### Stage 1: CPU Initiates a Transaction

The CPU needs to communicate with an external SPI peripheral.

For example, the CPU wants to transmit the hexadecimal data `A5` to an SPI peripheral.

The CPU initiates an APB write transaction by providing:

- `PADDR` – Address of the SPI register.
- `PWRITE` – Indicates a write operation.
- `PWDATA` – Data to be written.
- `PSEL` – Selects the SPI APB slave.
- `PENABLE` – Indicates the APB access phase.

If the processor system uses AXI, the AXI-to-APB bridge converts the processor's bus transaction into an APB transaction.

### Stage 2: APB Setup and Access Phases

The APB transaction consists of two main phases.

**1. Setup Phase**

- `PSEL = 1`
- `PENABLE = 0`
- The CPU provides the register address and control information.

**2. Access Phase**

- `PSEL = 1`
- `PENABLE = 1`
- The APB slave performs the requested read or write operation.
- `PREADY = 1` indicates that the transfer is ready to complete.

The APB slave interface detects the access phase and performs the corresponding register operation.

### Stage 3: SPI Register Configuration

The APB slave interface contains the SPI control, baud-rate, status, and data registers.

| Address | Register | Function |
|---|---|---|
| `3'b000` | CR1 | SPI main configuration |
| `3'b001` | CR2 | Additional SPI configuration |
| `3'b010` | BR | Baud-rate configuration |
| `3'b011` | SR | SPI status |
| `3'b101` | DR | Transmit and receive data |

The CPU configures the SPI controller before starting communication.

For example:

```verilog
apb_write(3'b000, 8'h50); // Configure CR1
apb_write(3'b010, 8'h02); // Configure baud rate
```

The CR1 value enables SPI operation and selects Master mode.

### Stage 4: CPU Writes Data into the SPI Data Register

Suppose the CPU wants to transmit:

```verilog
PWDATA = 8'hA5;
PADDR  = 3'b101;
PWRITE = 1'b1;
```

The APB slave detects a write operation to the Data Register.

The following internal operations take place:

1. `SPI_DR` stores the CPU data.
2. `dispatch_pending` indicates that transmission is pending.
3. When the SPI interface is ready, the data is transferred to `data_mosi_o`.
4. `send_data_o` generates the transmit-load control signal.

The parallel data is now available to the SPI shift register.

### Stage 5: Parallel-to-Serial Conversion

The shift register receives the parallel data:

```verilog
data_mosi_i = 8'b10100101;
```

When `send_data_i` is asserted, the shift register loads the data.

The shift register converts the parallel data into a serial bit stream.

For MSB-first transmission, the MOSI output is:

```text
1 -> 0 -> 1 -> 0 -> 0 -> 1 -> 0 -> 1
```

Each bit is transmitted according to the configured SPI clock polarity and phase.

### Stage 6: Baud Rate Generation and SPI Clock

The baud-rate generator generates the serial clock (`SCLK`) based on the SPI baud-rate configuration.

The baud-rate divisor is calculated using:

```verilog
BaudrateDivisor =
    (SPPR + 1) * (2 ** (SPR + 1));
```

The baud-rate generator uses:

- `CPOL` – Clock Polarity.
- `CPHA` – Clock Phase.
- `SPR` – SPI Baud Rate Prescaler.
- `SPPR` – SPI Baud Rate Pre-scaler.

The generated clock controls the shifting and sampling operations.

### Stage 7: Slave Selection

The SPI slave control module generates the slave-select signal (`SS`).

When the master starts transmission:

```text
SS = 0  -> SPI peripheral selected
SS = 1  -> SPI peripheral not selected
```

The SPI peripheral recognizes that it is selected when the active-low slave-select signal is asserted.

The current RTL controls the selection and transfer timing for an 8-bit data word.

### Stage 8: Data Transmission Through MOSI

The SPI Master transmits serial data through MOSI.

For the example data `A5`:

```text
CPU Data Register = A5

Binary Data        = 10100101

MOSI Transmission  = 1 0 1 0 0 1 0 1
```

The selected SPI peripheral receives the data using the SCLK signal.

### Stage 9: Data Reception Through MISO

SPI communication also supports receiving data from the peripheral.

The external SPI peripheral sends serial data through the MISO line.

The shift register samples the MISO input according to the configured CPOL and CPHA values.

The received serial bits are converted into an 8-bit parallel word.

For example:

```text
MISO Received Data = 01010101

Parallel Data      = 8'h55
```

The received parallel data is made available through `data_miso_o`.

### Stage 10: Received Data Stored in the Data Register

When the receive control signal is asserted, the APB slave interface stores the received parallel data into `SPI_DR`.

The SPI status flag `SPIF` is set to indicate that a transfer has completed and received data is available.

The CPU can then initiate an APB read transaction to access the received data.

For example:

```verilog
apb_read(3'b101);
```

The APB slave returns the contents of the SPI Data Register through `PRDATA`.

**Final Result:**

```text
CPU
 |
 | APB Write: 0xA5
 v
APB Slave Interface
 |
 v
SPI Data Register
 |
 v
Shift Register
 |
 v
MOSI = 10100101
 |
 v
SPI Peripheral
 |
 | Response through MISO
 v
Shift Register
 |
 v
SPI Data Register
 |
 | APB Read
 v
CPU
```

---

## 4. SPI Interface Signals

| Signal | Direction | Description |
|---|---|---|
| SCLK | Master to Slave | Serial clock generated by the SPI Master |
| MOSI | Master to Slave | Master Out, Slave In |
| MISO | Slave to Master | Master In, Slave Out |
| SS | Master to Slave | Active-low slave selection |

### SPI Communication

- MOSI carries data from the SPI Master to the peripheral.
- MISO carries data from the peripheral to the SPI Master.
- SCLK synchronizes serial data transmission and reception.
- SS selects the peripheral with which the master communicates.

---

## 5. RTL Module Description

The project contains the following major RTL modules.

### 1. `SPI_TOP.v`

The top-level module connects all internal SPI modules.

It connects the APB slave interface, baud-rate generator, shift register, and slave-select controller.

### 2. `apb_slave9.v`

Implements the APB slave interface and SPI internal registers.

Responsibilities:

- APB read and write operations.
- SPI register configuration.
- Data register management.
- Transmit control generation.
- Receive data storage.
- SPI status and interrupt generation.

### 3. `baudrate_generator.v`

Generates the SPI serial clock based on the baud-rate configuration.

Responsibilities:

- SCLK generation.
- CPOL and CPHA control.
- Data sampling timing.
- Data shifting timing.

### 4. `shift_register.v`

Performs parallel-to-serial transmission and serial-to-parallel reception.

Responsibilities:

- Loads transmit data.
- Generates serial MOSI data.
- Samples serial MISO data.
- Supports MSB-first and LSB-first operation.

### 5. `spi_slave_control_select.v`

Controls the SPI slave-select signal and transfer timing.

Responsibilities:

- Activates and deactivates SS.
- Controls transfer timing.
- Generates receive control.
- Generates transfer-in-progress status.

---

## 6. Simulation and Verification

The design is simulated using **QuestaSim / ModelSim**.

The testbench is:

```text
tb/spi_top_block_tb.v
```

The testbench performs the following operations:

1. Generates the APB clock.
2. Applies reset.
3. Configures SPI control registers.
4. Configures the baud-rate register.
5. Writes transmit data into the SPI Data Register.
6. Drives simulated peripheral data on MISO.
7. Reads received data through APB.

### Example Testbench Transactions

```verilog
initialize();
reset();

// Configure SPI Master
apb_write(3'b000, 8'h50);

// Configure Baud Rate
apb_write(3'b010, 8'h02);

// Write transmit data
apb_write(3'b101, 8'hA5);

// Simulate peripheral response through MISO
in_0(8'h55);

// Read received data
#100;
apb_read(3'b101);

#200;
$finish;
```

### Simulation Commands

Navigate to the RTL directory:

```bash
cd rtl
```

Compile the Verilog files:

```bash
vlog -work work *.v
```

Run the testbench:

```bash
vsim -vopt work.spi_top_block_tb -c -do "run -all; exit"
```

---

## 7. Code Coverage

Functional simulation and code coverage are used to evaluate the RTL implementation.

Example QuestaSim coverage command:

```bash
vsim -coverage -vopt -c -work ../rtl/work spi_top_block_tb -do "coverage save -onexit -codeAll spi_coverage.ucdb; run -all; exit"
```

Coverage analysis helps identify which parts of the RTL have been exercised during simulation.

Coverage can include:

- Statement coverage.
- Branch coverage.
- Condition coverage.
- Expression coverage.
- FSM coverage.

---

## 8. RTL Synthesis

The design is synthesized using **Synopsys Design Compiler**.

The synthesis process converts RTL code into a gate-level netlist using the target standard-cell library.

The synthesis flow includes:

1. Reading Verilog RTL files.
2. Analyzing and elaborating the design.
3. Applying timing constraints.
4. Performing logic synthesis.
5. Mapping logic to standard cells.
6. Generating synthesis reports.

### Synthesis Reports

The following reports are generated:

- Area report.
- Timing report.
- Quality of Results (QoR) report.
- Cell usage report.
- Design checks report.

The generated gate-level netlist and reports are used to evaluate the synthesized design.

---

## 9. Tools and Technologies Used

| Tool / Technology | Purpose |
|---|---|
| Verilog HDL | RTL design |
| SystemVerilog | Verification practice |
| QuestaSim / ModelSim | RTL simulation |
| Synopsys Design Compiler | Logic synthesis |
| Linux / MobaXterm | Design environment |
| AMBA APB | Processor-to-peripheral register interface |
| SPI Protocol | Serial peripheral communication |
| Git / GitHub | Version control |

---

## 10. Applications

SPI communication is commonly used to connect processors with peripheral devices such as:

- Flash memory.
- Temperature and pressure sensors.
- ADC and DAC devices.
- OLED displays.
- EEPROM.
- Other SPI-compatible peripheral controllers.

---

## 11. Project Directory Structure

```text
APB_BASED_SPI_MASTER_IP_CORE/
|
|-- rtl/
|   |-- SPI_TOP.v
|   |-- apb_slave9.v
|   |-- baudrate_generator.v
|   |-- shift_register.v
|   |-- spi_slave_control_select.v
|
|-- tb/
|   |-- spi_top_block_tb.v
|   |-- covhtmlreport/
|
|-- synth/
|   |-- spi_top_synthesis.tcl
|
|-- reports/
|
|-- lib/
|
|-- lint/
|
|-- README.md
```

---

## 12. Conclusion

The APB-Based SPI Master IP Core demonstrates the integration of a processor-side APB interface with an SPI Master controller.

The CPU configures the SPI controller through APB registers and writes parallel data into the SPI Data Register. The SPI Master converts this data into serial form and transmits it to an external peripheral through MOSI. Received data is sampled through MISO, converted into parallel form, stored in the Data Register, and made available to the CPU through an APB read operation.

This project demonstrates practical knowledge of AMBA APB, SPI protocol, Verilog RTL design, FSM-based control, serial communication, RTL simulation, code coverage, and logic synthesis.

**Project Focus:** RTL Design and Implementation of an APB-Based SPI Master IP Core.
