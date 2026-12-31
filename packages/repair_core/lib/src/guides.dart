/// Help that is built into the app, so it also opens without internet. The
/// admin adds more by making a folder with the same name.
typedef Topic = ({
  String name,
  String icon,

  /// Folders whose files also show on this page.
  List<String> folders,

  /// Title -> text.
  Map<String, String> guides,
});

const topics = <Topic>[
  (
    name: 'Mobile Tips',
    icon: 'tip',
    folders: [],
    guides: {
      'Before you open a phone':
          '1. Ask what happened: did it fall, get wet, or was it opened before?\n\n2. Write down every problem you see and show it to the customer.\n\n3. Save the customer\'s data first, if the phone still works.\n\n4. Turn the phone off.\n\n5. Disconnect the battery before you touch any other connector.\n\n6. Keep the screws in order. A long screw in the wrong hole can cut the board.',
      'Phone fell in water':
          '1. Do not charge it and do not turn it on.\n\n2. Turn it off and take out the SIM tray.\n\n3. Open it soon and disconnect the battery. Rust starts within hours.\n\n4. Clean the board with isopropyl alcohol (IPA, 99%) and a soft brush. Clean under the shields too.\n\n5. Let it dry completely.\n\n6. Check the main battery line for a short before you connect a battery.\n\nRice does not remove the water or the rust.',
      'Swollen battery':
          'A swollen battery can catch fire.\n\n1. Stop charging and stop using the phone.\n\n2. Never press it, bend it, or make a hole in it.\n\n3. Remove it with plastic tools and the right glue remover, not with metal and not with strong heat.\n\n4. Keep it outside, in sand or a metal box, away from anything that burns.\n\n5. Take it to a place that recycles batteries.',
      'Make a battery last longer':
          '• Keep it between 20% and 80% when you can.\n\n• Heat is the worst enemy. Do not leave the phone in the sun or charge it under a pillow.\n\n• Use a good charger and cable.\n\n• Lower the screen light. The screen uses the most power.\n\n• A battery below about 80% health is worth changing.',
      'Work safely with heat':
          '• Take the battery out before you use hot air near it.\n\n• Cover plastic parts and nearby chips with heat tape.\n\n• Start low and raise the heat slowly. Move the nozzle in circles.\n\n• Never pull a chip. When the solder melts it moves by itself.\n\n• Work where there is fresh air. Do not breathe the smoke.',
    }
  ),
  (
    name: 'Repair Guides',
    icon: 'tools',
    folders: ['Common Faults'],
    guides: {
      'Phone does not charge': notCharging,
      'Phone is dead': deadPhone,
      'No network or no signal':
          '1. Turn flight mode on and off. Try another SIM card.\n\n2. Dial *#06#. No IMEI means a software or baseband problem.\n\n3. Check that the network settings are on automatic.\n\n4. Open the phone. Check the antenna cable and its contacts.\n\n5. Look for water or rust near the network ICs.\n\n6. Compare the lines around the network power IC with the schematic.',
      'Screen is black but the phone works':
          '1. Call the phone. If it rings, the board works.\n\n2. Shine a torch on the screen. If you see a faint picture, the backlight is broken.\n\n3. Disconnect the screen, clean the connector and connect it again.\n\n4. Try a good screen.\n\n5. Still black? Check the screen connector pins in diode mode, then the display and backlight ICs.',
      'Touch does not work':
          '1. Restart the phone. Remove the glass guard.\n\n2. Clean the screen and dry it.\n\n3. Connect the screen connector again.\n\n4. Try a good screen.\n\n5. Still no touch? Measure the touch power and I2C lines at the connector.',
      'No sound or people cannot hear you':
          '1. Clean the speaker and microphone holes with a soft, dry brush.\n\n2. Turn Bluetooth off. The sound may go to another device.\n\n3. Record your voice and play it back. This shows if the microphone or the speaker is bad.\n\n4. Test the speaker with the multimeter. A good one is often about 8 ohms, an earpiece about 32 ohms.\n\n5. Change the part, then check the audio lines on the board.',
      'Phone gets hot':
          '1. Close apps and remove the ones you do not know.\n\n2. Try another charger.\n\n3. Phone off and still hot? A part on the board is shorted.\n\n4. Connect the DC power supply without pressing power. The current should be close to zero.\n\n5. If it is not, find the hot part with a thermal camera, alcohol or freeze spray.',
      'Phone restarts again and again':
          '1. Charge it fully, then try safe mode.\n\n2. Check that the power button is not stuck.\n\n3. Try a good battery.\n\n4. Update or install the software again. Save the data first.\n\n5. Disconnect the cameras, sensors and flex cables one at a time. If it stops restarting, you found the bad part.',
    }
  ),
  (
    name: 'Abbreviations',
    icon: 'letters',
    folders: ['Schematic Short Codes'],
    guides: {},
  ),
  (
    name: 'DC Readings',
    icon: 'meter',
    folders: [],
    guides: {
      'Set up the power supply':
          '1. Set the voltage to 4.0V. This is close to a full battery.\n\n2. Set the current limit to 2A. While you look for a short, use 1A or less.\n\n3. Connect RED to battery plus (+) and BLACK to battery minus (−). Check it twice.\n\n4. Look at the current before you press the power button.\n\n5. Press the power button and watch how the current changes.\n\nThe numbers in these guides are only a rough help. They are different for every model. Compare with a good phone of the same model.',
      'Current before you press power':
          'A good phone that is off uses almost nothing, close to 0.00A.\n\n• A small current that stays, like 0.01A to 0.10A: something leaks. Water, rust or a weak part.\n\n• A high current at once, like 1A or more: the main battery line is shorted to ground. Turn the supply off.\n\nFind the hot part with a thermal camera, alcohol or freeze spray. Remove it and measure again.',
      '0.00A after you press power':
          'The board does not react.\n\n1. Check the battery connector and its pins.\n\n2. Check the power button, its flex and its line on the board.\n\n3. Check that battery voltage reaches the power IC.\n\n4. Then suspect the power IC.',
      'Small current that does not change':
          'For example it goes to about 0.02A to 0.10A and stays there.\n\nThe power IC starts, but the CPU does not.\n\n1. Check the voltages that come out of the power IC.\n\n2. Check the main clock crystal.\n\n3. Check for cracked solder under the CPU, memory or power IC, mostly after a fall.\n\n4. If the current stops a little higher, the storage chip or the software may be bad.',
      'Current goes up, then falls to zero':
          'The phone starts, then stops.\n\n• It repeats: the phone is in a restart loop. Check the software, storage and sensors.\n\n• It happens once: a line that turns on later is shorted. Check the voltages in the order in which they start.',
      'Normal start':
          'The current goes up and down while the phone starts, often between about 0.1A and 1A, because the CPU, screen and network turn on one after another.\n\nWhen it stands still with the screen on, it becomes calm. With the screen off it falls close to zero.\n\nNormal current but no picture? Look at the screen, its connector and the backlight.',
    }
  ),
  (
    name: 'Multimeter',
    icon: 'multi',
    folders: [],
    guides: {
      'Using a multimeter': useMultimeter,
      'Measure voltage':
          'The phone must have power.\n\n1. Turn the multimeter to DC voltage (V with a straight line). Choose 20V if it is not automatic.\n\n2. Put the BLACK probe on ground.\n\n3. Touch the RED probe to the point.\n\n4. Read the number.\n\n• Battery: about 3.4V to 4.4V\n• Charger: about 5V, more with fast charging\n\nDo not let the probe slip between two pins.',
      'Find a short circuit':
          'No power and no battery.\n\n1. Choose the sound mode (continuity).\n\n2. Put one probe on ground and the other on a capacitor.\n\n3. One side of a capacitor is ground, so a beep there is normal. A beep on BOTH sides means a short.\n\n4. All capacitors on the same line will beep. Only one part is bad.\n\n5. Inject a low voltage with a low current limit and look for the part that gets hot.',
      'Read diode mode':
          'No power and no battery. RED on ground, BLACK on the point.\n\n• 0.200 to 0.800: often normal\n• Close to 0: shorted to ground\n• OL or 1: the line is broken or has no part\n\nAlways compare with a good board or with the schematic.',
      'Measure a resistor or coil':
          'No power and no battery.\n\n1. Choose Ω.\n\n2. Touch both ends of the part.\n\n3. A coil or a fuse should be close to 0 Ω. If it shows OL, it is broken.\n\n4. A resistor on the board can read lower than its real value, because other parts are connected to it. Take it off to be sure.',
      'Test a battery':
          '1. Choose DC voltage.\n\n2. Put RED on plus (+) and BLACK on minus (−). Take the outer pins of the connector.\n\n• 3.7V to 4.4V: good charge\n• Below 3.4V: empty, charge it\n• Below 2.5V: the battery is damaged, change it\n\nA good voltage does not prove a good battery. If it falls fast when the phone starts, change it.',
    }
  ),
];

const notCharging =
    'Check these in order. Start with the cheapest fix.\n\n1. Try another cable and charger.\n\n2. Clean the charging port with a soft brush.\n\n3. Measure the port. You should see about 5V on VBUS.\n\n4. No 5V? Change the charging board or flex.\n\n5. 5V is there? Try a good battery.\n\n6. Still not charging? Check the charging IC and the parts around it.';
const deadPhone =
    '1. Charge for 15 minutes, then try again.\n\n2. Measure the battery. Below 3.4V is too low to start.\n\n3. Connect a DC power supply at 4.0V and watch the current.\n\n• Current before pressing power: the main battery line is shorted.\n• No current after pressing power: check the power button and its line.\n• Small current that stays the same: the phone may have a boot or storage problem.';
const useMultimeter =
    '1. Turn the phone off and take the battery out.\n\n2. Turn the multimeter to diode mode.\n\n3. Put the RED probe on ground (any metal shield).\n\n4. Touch the BLACK probe to the point you want to check.\n\n5. Compare the number with a good board.\n\n• Near 0 means the line is shorted to ground.\n• OL means the line is open (broken).';

/// Short names found in schematics, with their meaning.
const abbreviations = <String, String>{
  'ADC': 'Turns a voltage into a number (analog to digital converter)',
  'AMOLED': 'Screen where every dot makes its own light',
  'ANT': 'Antenna',
  'AP': 'Application processor, the main CPU',
  'AVDD': 'Supply voltage for analog parts',
  'BAT_ID': 'Line that tells the phone which battery is connected',
  'BB': 'Baseband, the part that talks to the network',
  'BGA': 'Chip with solder balls under it',
  'BL': 'Backlight',
  'BT': 'Bluetooth',
  'BUCK': 'Step-down voltage regulator',
  'BOOST': 'Step-up voltage regulator',
  'CLK': 'Clock signal',
  'CPU': 'Main processor',
  'CSI': 'Fast data lines from the camera',
  'DSI': 'Fast data lines to the screen',
  'DVDD': 'Supply voltage for digital parts',
  'EMI': 'Filter against disturbance',
  'EMMC': 'Storage chip, older type',
  'EN': 'Enable: turns a part on',
  'ESD': 'Protection against static electricity',
  'FET': 'Electronic switch (transistor)',
  'FPC': 'Flex cable or its connector',
  'GND': 'Ground',
  'GPIO': 'Pin that software can turn on and off',
  'GPS': 'Finds where the phone is',
  'I2C': 'Data lines between chips (SDA and SCL)',
  'IC': 'Chip (integrated circuit)',
  'IMEI': 'The number of the phone, 15 digits',
  'INT': 'Interrupt: a part asks the CPU to look at it',
  'IOVDD': 'Supply voltage for data lines, often 1.8V',
  'LCD': 'Screen with a backlight',
  'LDO': 'Small voltage regulator',
  'LED': 'Small light',
  'LNA': 'Amplifier for weak network signals',
  'MIC': 'Microphone',
  'MIPI': 'Fast data lines for screen and camera',
  'NC': 'Not connected',
  'NFC': 'Payments and tags at very short distance',
  'NTC': 'Part that measures heat',
  'OCP': 'Protection against too much current',
  'OTG': 'Use a USB stick or keyboard with the phone',
  'OVP': 'Protection against too much voltage',
  'PA': 'Power amplifier for the network signal',
  'PCB': 'The board',
  'PMIC': 'Power IC: makes the voltages for the phone',
  'PWM': 'Fast on and off, used to set light or speed',
  'PWRKEY': 'Power button line',
  'RAM': 'Working memory',
  'RCV': 'Earpiece (receiver)',
  'RF': 'Radio signals',
  'RST': 'Reset',
  'RTC': 'Clock that keeps the time',
  'RX': 'Receive',
  'SCL': 'I2C clock line',
  'SDA': 'I2C data line',
  'SPI': 'Data lines between chips, faster than I2C',
  'SPK': 'Loudspeaker',
  'SW': 'Switch or switching point of a regulator',
  'TP': 'Test point. Near the screen it can mean touch panel',
  'TVS': 'Diode that protects against high voltage',
  'TX': 'Send (transmit)',
  'UART': 'Simple data lines, used to read the boot log',
  'UFS': 'Storage chip, newer and faster than EMMC',
  'USIM': 'SIM card lines',
  'VBAT': 'Battery voltage',
  'VBUS': '5V from the charger',
  'VCC': 'Supply voltage',
  'VDD': 'Supply voltage of a chip',
  'VIB': 'Vibration motor',
  'VPH_PWR': 'Main power line (Qualcomm)',
  'VREF': 'Reference voltage',
  'VSYS': 'Main power line (MediaTek)',
  'WLAN': 'Wi-Fi',
  'XTAL': 'Clock crystal',
};

const comingSoonText = 'Hardware schematics and bitmap solutions';

/// Used until the admin writes their own.
const termsText = '''
By using Repair Link you agree to these terms.

1. What the app is for
Repair Link helps you find parts, diagrams, codes and guides for phone repair.

2. Check before you buy or repair
We try to keep the information correct, but it can contain mistakes. Always check a part before you buy or fit it. You repair at your own risk. As far as the law allows, we are not responsible for damage, lost data or lost money.

3. Your account
Give correct details and keep your password secret. We can block an account that is used for fraud or abuse.

4. Orders
An order is a request. It is final when we confirm it with you. Prices and stock can change before that.

5. Experts
Experts work for themselves. Agree on the price and the work with them before you start.

6. Use it honestly
Do not use the app for stolen phones, or to change an IMEI number.

7. Changes
We can change these terms. The newest version is always on this page.

Questions? Use Contact us in the More menu.''';

const privacyText = '''
This page says what Repair Link knows about you and why.

What you give us
• Your name, phone number and email, when you make an account.
• Your orders, with the address you type.
• The questions and issues you send us.
• Your skill and location, if you join as an expert. After approval, everyone can see your expert details, with your phone number.

What stays on your phone
• Your cart and your saved items.

Who helps us
• Google Firebase keeps the accounts and data.
• Google AdMob shows the ads. It can use the advertising ID of your phone and data about how you use ads. You can reset or delete this ID in the settings of your phone.
• WhatsApp and Telegram have their own rules when you contact us there.

What we do with it
We use your details to run your account, deliver orders and answer you. We do not sell them.

Delete your data
Open More, then My account, then Delete my account. This removes your login and profile. Orders and questions that you sent before can stay in our records. Ask us if you want them removed too.

Questions? Use Contact us in the More menu.''';
