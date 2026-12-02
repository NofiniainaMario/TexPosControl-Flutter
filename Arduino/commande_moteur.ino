#include <math.h>
// ✅ ESORINA : #include <EEPROM.h>

// ===== PERSISTANCE POSITION =====
// ✅ ESORINA NY ADDR_X, ADDR_Y, ADDR_Angle, ADDR_MAGIC
// (ny Flutter no mitahiry)

float posX = 0.0;
float posY = 0.0;
float posAngle = 0.0;

long stepCountX = 0;
long stepCountY = 0;
long stepCountZ = 0;

// ===== Moteur 1 (axe Y) — PD5, PD6, PD7 =====
const int DIR2 = 5;
const int STEP2 = 6;
const int ENABLE2 = 7;

// ===== Moteur 2 (axe X) =====
const int DIR1 = 9;
const int STEP1 = 10;
const int ENABLE1 = 8;

// ===== Moteur 3 (axe Z) =====
const int DIR3 = 4;
const int STEP3 = 3;
const int ENABLE3 = 2;

String command = "";

bool motor1Running = false;
bool motor2Running = false;
bool motor3Running = false;

unsigned long lastStepTime1 = 0;
unsigned long lastStepTime2 = 0;
unsigned long lastStepTime3 = 0;

unsigned long stepDelay = 20000;

const float STEP_PER_MM = 25.0;
const float STEPS_PER_DEG = 5.0;

bool zeroYRunning = false;
bool zeroXRunning = false;
bool zeroZRunning = false;

long zeroStepsY = 0;
long zeroStepsX = 0;
long zeroStepsZ = 0;

long zeroCurrentStepY = 0;
long zeroCurrentStepX = 0;
long zeroCurrentStepZ = 0;

// ===== TIMEOUT =====
unsigned long lastCommandTime = 0;
const unsigned long TIMEOUT_MS = 2000;  // 2s

// ===== PARAMÈTRES =====
const float MASSE_KG = 20.0;
const float RAYON_M = 0.01;
const float PITCH_M = 0.002;
const float EFFICACITE = 0.3;
const float G = 9.81;

const float TORQUE_HOLDING = 0.4;
const float I_RATED = 1.5;

const float VREF = 0.6;
const float RSENSE = 0.05;

// ===== PROTOTYPES =====
void handleCommand(String cmd);
void afficherTorque();
float torquePulley();
float torqueLeadscrew();
float torqueDisponible(float vitesse_step_s);

// ✅ ESORINA : void loadPosition() { ... }
// ✅ ESORINA : void savePosition() { ... }
// ✅ ESORINA : void maybeSavePosition() { ... }

// =========================
// ========== SETUP ========
// =========================
void setup() {
  Serial.begin(9600);

  pinMode(DIR1, OUTPUT);
  pinMode(STEP1, OUTPUT);
  pinMode(ENABLE1, OUTPUT);
  pinMode(DIR2, OUTPUT);
  pinMode(STEP2, OUTPUT);
  pinMode(ENABLE2, OUTPUT);
  pinMode(DIR3, OUTPUT);
  pinMode(STEP3, OUTPUT);
  pinMode(ENABLE3, OUTPUT);

  digitalWrite(ENABLE1, HIGH);
  digitalWrite(ENABLE2, HIGH);
  digitalWrite(ENABLE3, HIGH);

  Serial.println("Arduino pret");

  // ✅ TSY MIANTsoA loadPosition() INTSONY
  // Ny Flutter no handefa ny position amin'ny SET_POS

  // Position initiale = 0
  posX = 0.0;
  posY = 0.0;
  posAngle = 0.0;
  stepCountX = 0;
  stepCountY = 0;
  stepCountZ = 0;

  Serial.print("POS_X:");
  Serial.println(posX, 2);
  Serial.print("POS_Y:");
  Serial.println(posY, 2);
  Serial.print("POS_A:");
  Serial.println(posAngle, 2);

  lastCommandTime = millis();
}

// =========================
// ========== LOOP =========
// =========================
void loop() {
  while (Serial.available()) {
    char c = Serial.read();
    if (c == '\n' || c == '\r') {
      if (command.length() > 0) {
        command.trim();
        command.toUpperCase();
        handleCommand(command);
        command = "";
      }
    } else {
      command += c;
    }
  }

  // ✅ TIMEOUT : raha tsy misy commande ao anatin'ny 2s, mijanona
  if (motor1Running || motor2Running || motor3Running) {
    if (millis() - lastCommandTime > TIMEOUT_MS) {
      motor1Running = false;
      motor2Running = false;
      motor3Running = false;
      digitalWrite(ENABLE1, HIGH);
      digitalWrite(ENABLE2, HIGH);
      digitalWrite(ENABLE3, HIGH);
      posX = stepCountX / STEP_PER_MM;
      posY = stepCountY / STEP_PER_MM;
      posAngle = stepCountZ / STEPS_PER_DEG;
      // ✅ TSY MANORATRA EEPROM (ny Flutter no mitahiry)
      Serial.println("TIMEOUT");
    }
  }

  // Moteur 1 (Y)
  if (motor1Running) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime1 >= stepDelay) {
      digitalWrite(STEP1, HIGH);
      delayMicroseconds(10);
      digitalWrite(STEP1, LOW);
      lastStepTime1 = currentMicros;
      stepCountY += (digitalRead(DIR1) ? +1 : -1);
      // ✅ TSY MIANTsoA maybeSavePosition() INTSONY
    }
  }
  // Retour 0 Y
  else if (zeroYRunning) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime1 >= stepDelay) {
      digitalWrite(DIR1, 0);
      digitalWrite(STEP1, 1);
      delayMicroseconds(10);
      digitalWrite(STEP1, 0);
      lastStepTime1 = currentMicros;
      zeroCurrentStepY++;

      if (zeroCurrentStepY >= zeroStepsY) {
        zeroYRunning = false;
        motor1Running = false;
        digitalWrite(ENABLE1, 1);
        stepCountY = 0;
        posY = 0.0;
        // ✅ TSY MIANTsoA savePosition() INTSONY
        Serial.println("DONE_Y");
      }
    }
  }

  // Moteur 2 (X)
  if (motor2Running) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime2 >= stepDelay) {
      digitalWrite(STEP2, HIGH);
      delayMicroseconds(10);
      digitalWrite(STEP2, LOW);
      lastStepTime2 = currentMicros;
      stepCountX += (digitalRead(DIR2) ? +1 : -1);
      // ✅ TSY MIANTsoA maybeSavePosition() INTSONY
    }
  }
  // Retour 0 X
  else if (zeroXRunning) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime2 >= stepDelay) {
      digitalWrite(DIR2, 0);
      digitalWrite(STEP2, 1);
      delayMicroseconds(10);
      digitalWrite(STEP2, 0);
      lastStepTime2 = currentMicros;
      zeroCurrentStepX++;

      if (zeroCurrentStepX >= zeroStepsX) {
        zeroXRunning = false;
        motor2Running = false;
        digitalWrite(ENABLE2, 1);
        stepCountX = 0;
        posX = 0.0;
        // ✅ TSY MIANTsoA savePosition() INTSONY
        Serial.println("DONE_X");
      }
    }
  }

  // Moteur 3 (Z / angle)
  if (motor3Running) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime3 >= stepDelay) {
      digitalWrite(STEP3, HIGH);
      delayMicroseconds(10);
      digitalWrite(STEP3, LOW);
      lastStepTime3 = currentMicros;
      stepCountZ += (digitalRead(DIR3) ? +1 : -1);
      // ✅ TSY MIANTsoA maybeSavePosition() INTSONY
    }
  }
  // Retour 0 Z
  else if (zeroZRunning) {
    unsigned long currentMicros = micros();
    if (currentMicros - lastStepTime3 >= stepDelay) {
      digitalWrite(STEP3, HIGH);
      delayMicroseconds(10);
      digitalWrite(STEP3, LOW);
      lastStepTime3 = currentMicros;
      zeroCurrentStepZ++;

      if (zeroCurrentStepZ >= zeroStepsZ) {
        zeroZRunning = false;
        motor3Running = false;
        digitalWrite(ENABLE3, HIGH);
        digitalWrite(DIR3, LOW);
        stepCountZ = 0;
        posAngle = 0.0;
        // ✅ TSY MIANTsoA savePosition() INTSONY
        Serial.println("DONE_Z");
      }
    }
  }
}

// =========================
// ====== COMMANDES ========
// =========================
void handleCommand(String cmd) {
  // ✅ Rehefa misy commande, dia havaozina ny lastCommandTime
  lastCommandTime = millis();

  // ----------- Moteur 1 (Y) -----------
  if (cmd == "UP") {
    digitalWrite(DIR1, HIGH);
    digitalWrite(ENABLE1, LOW);
    motor1Running = true;
  } else if (cmd == "DOWN") {
    digitalWrite(DIR1, LOW);
    digitalWrite(ENABLE1, LOW);
    motor1Running = true;
  } else if (cmd == "OFF") {
    motor1Running = false;
    zeroYRunning = false;
    zeroCurrentStepY = 0;

    digitalWrite(ENABLE1, HIGH);
    posY = stepCountY / STEP_PER_MM;
  }

  // ----------- Moteur 2 (X) -----------
  else if (cmd == "RIGHT") {
    digitalWrite(DIR2, HIGH);
    digitalWrite(ENABLE2, LOW);
    motor2Running = true;
  } else if (cmd == "LEFT") {
    digitalWrite(DIR2, LOW);
    digitalWrite(ENABLE2, LOW);
    motor2Running = true;
  } else if (cmd == "OFF1") {
    motor2Running = false;
    zeroXRunning = false;
    zeroCurrentStepX = 0;

    digitalWrite(ENABLE2, HIGH);
    digitalWrite(DIR2, LOW);
    posX = stepCountX / STEP_PER_MM;

    Serial.println(">>> OFF1");
  }

  // ----------- Moteur 3 (Angle) -----------
  else if (cmd == "ANGLE1") {
    digitalWrite(DIR3, HIGH);
    digitalWrite(ENABLE3, LOW);
    motor3Running = true;
  } else if (cmd == "ANGLE2") {
    digitalWrite(DIR3, LOW);
    digitalWrite(ENABLE3, LOW);
    motor3Running = true;
  } else if (cmd == "OFF3") {
    motor3Running = false;
    zeroZRunning = false;
    zeroCurrentStepZ = 0;

    digitalWrite(ENABLE3, HIGH);
    digitalWrite(DIR3, LOW);
    posAngle = stepCountZ / STEPS_PER_DEG;

    Serial.println(">>> OFF3");
  }

  // RETOUR Y = 0
  else if (cmd.startsWith("ZERO_Y:")) {
    float distance = cmd.substring(7).toFloat();
    zeroStepsY = (long)(fabs(distance) * STEP_PER_MM);
    zeroCurrentStepY = 0;
    motor1Running = false;
    zeroYRunning = true;
    digitalWrite(DIR1, 0);
    digitalWrite(ENABLE1, 0);
    lastStepTime1 = micros();
  }

  // RETOUR X = 0
  else if (cmd.startsWith("ZERO_X:")) {
    float distance = cmd.substring(7).toFloat();
    zeroStepsX = (long)(fabs(distance) * STEP_PER_MM);
    zeroCurrentStepX = 0;
    motor2Running = false;
    zeroXRunning = true;
    digitalWrite(DIR2, 0);
    digitalWrite(ENABLE2, 0);
    lastStepTime2 = micros();
  }

  // RETOUR Z = 0
  else if (cmd.startsWith("ZERO_Z:")) {
    float distance = cmd.substring(7).toFloat();
    zeroStepsZ = (long)(fabs(distance) * STEPS_PER_DEG);
    zeroCurrentStepZ = 0;
    motor3Running = false;
    zeroZRunning = true;
    digitalWrite(DIR3, distance >= 0 ? LOW : HIGH);
    digitalWrite(ENABLE3, LOW);
    lastStepTime3 = micros();
  }

  // ===== SET_POS : ny Flutter no mandefa ny position =====
  // Format : SET_POS:X:Y:A
  else if (cmd.startsWith("SET_POS:")) {
    int firstColon = cmd.indexOf(':', 8);
    int secondColon = cmd.indexOf(':', firstColon + 1);
    if (firstColon > 0 && secondColon > 0) {
      posX = cmd.substring(8, firstColon).toFloat();
      posY = cmd.substring(firstColon + 1, secondColon).toFloat();
      posAngle = cmd.substring(secondColon + 1).toFloat();
      stepCountX = (long)roundf(posX * STEP_PER_MM);
      stepCountY = (long)roundf(posY * STEP_PER_MM);
      stepCountZ = (long)roundf(posAngle * STEPS_PER_DEG);
      Serial.println("SET_POS_OK");
    }
  }

  // ===== GET_POS : ny Flutter no mangataka ny position =====
  else if (cmd == "GET_POS") {
    Serial.print("POS_X:");
    Serial.println(posX, 2);
    Serial.print("POS_Y:");
    Serial.println(posY, 2);
    Serial.print("POS_A:");
    Serial.println(posAngle, 2);
    Serial.println("POS_END");
  }

  // ===== RESET_POS : mamerina ny position ho 0 =====
  else if (cmd == "RESET_POS") {
    posX = posY = posAngle = 0.0;
    stepCountX = stepCountY = stepCountZ = 0;
    // ✅ TSY MIANTsoA savePosition() INTSONY
    Serial.println("POS_RESET_OK");
  }

  // HEARTBEAT : signal de maintien Bluetooth
  else if (cmd == "KEEPALIVE") {
    // Tsy manao mouvement.
    // Ny lastCommandTime dia efa nohavaozina etsy ambony.
  }

  // ----------- Vitesse -----------
  else if (cmd == "V01") { stepDelay = 40000; afficherTorque(); }
  else if (cmd == "V02") { stepDelay = 20000; afficherTorque(); }
  else if (cmd == "V03") { stepDelay = 13333; afficherTorque(); }
  else if (cmd == "V04") { stepDelay = 10000; afficherTorque(); }
  else if (cmd == "V10") { stepDelay = 4000;  afficherTorque(); }
  else if (cmd == "V20") { stepDelay = 2000;  afficherTorque(); }
  else if (cmd == "V40") { stepDelay = 1000;  afficherTorque(); }
  else if (cmd == "V50") { stepDelay = 800;   afficherTorque(); }
  else if (cmd == "TORQUE") { afficherTorque(); }
}

// =========================================================
// ================== CALCUL TORQUE ========================
// =========================================================

float torquePulley() {
  float force = MASSE_KG * G;
  return force * RAYON_M;
}

float torqueLeadscrew() {
  float force = MASSE_KG * G;
  return (force * PITCH_M) / (2 * PI * EFFICACITE);
}

float torqueDisponible(float vitesse_step_s) {
  float courant = VREF / (8.0 * RSENSE);
  float facteur = 1.0;
  if (vitesse_step_s > 200) facteur = 0.8;
  if (vitesse_step_s > 500) facteur = 0.5;
  if (vitesse_step_s > 1000) facteur = 0.3;
  return TORQUE_HOLDING * (courant / I_RATED) * facteur;
}

void afficherTorque() {
  float vitesse = 1000000.0 / stepDelay;
  float t_ilaina_pulley = torquePulley();
  float t_ilaina_leadscrew = torqueLeadscrew();
  float t_azo = torqueDisponible(vitesse);

  Serial.println("===== TORQUE =====");
  Serial.print("Vitesse: ");
  Serial.print(vitesse);
  Serial.print(" step/s (");
  Serial.print(vitesse / STEP_PER_MM);
  Serial.println(" mm/s)");

  Serial.print("Torque ilaina (pulley):    ");
  Serial.print(t_ilaina_pulley, 3);
  Serial.println(" N.m");

  Serial.print("Torque ilaina (leadscrew): ");
  Serial.print(t_ilaina_leadscrew, 3);
  Serial.println(" N.m");

  Serial.print("Torque azo:                ");
  Serial.print(t_azo, 3);
  Serial.println(" N.m");

  if (t_azo < t_ilaina_leadscrew) {
    Serial.println(">>> TSY AMPY NY TORQUE — very steps !");
  } else if (t_azo < t_ilaina_pulley) {
    Serial.println(">>> AMPY amin'ny leadscrew, TSY AMPY amin'ny pulley.");
  } else {
    Serial.println(">>> AMPY NY TORQUE.");
  }
  Serial.println("===================");
}