/* rand_pairs.S : BK-Forge SoC test program */
    .option norelax
    .option norvc
    .section .text
    .global _start
_start:
    li x8, 0x80300000
    li x9, 0x80300800
    li x5, 0x671f400b
    li x6, 1024
    mv x7, x8
fill:
    sw x5, 0(x7)
    slli x10, x5, 7
    xor x5, x5, x10
    srli x10, x5, 9
    xor x5, x5, x10
    addi x7, x7, 4
    addi x6, x6, -1
    bnez x6, fill
    li x3, 0xa999ff19
    li x4, 0xfb793e7a
    li x5, 0x1d7cd3a9
    li x6, 0xd8a41866
    li x7, 0x1f6034b9
    li x10, 0x8fe02e28
    li x11, 0x19baa111
    li x12, 0x64ee34bd
    li x13, 0x6c71ed6d
    li x14, 0x4649d14e
    li x15, 0x03bdf56d
    li x16, 0x14de21bd
    li x17, 0xd4ca9e31
    li x18, 0x8731a8d5
    li x19, 0x8bc7c036
    li x20, 0xcad32f76
    li x21, 0xc1721505
    li x22, 0x1cdec9ac
    li x23, 0xa5c87390
    li x24, 0x25997ff2
    li x25, 0xb6bed0c2
    li x26, 0x80b3ed0c
    li x27, 0xb167b55b
    li x28, 0xf8d9e53c
    li x29, 0xa26a5ac7
    li x30, 0x41f3d320
    li x31, 0x37574111
L0:
    andi x20, x13, -1083
L1:
    bne x20, x17, L5
L2:
    .option push
    .option rvc
    c.addi x13, 15
    .option pop
L3:
    beq x13, x17, L4
L4:
    rem x22, x21, x20
L5:
    or x22, x14, x18
L6:
    call leaf0
L7:
    slti x26, x22, 1409
L8:
    sra x28, x21, x26
L9:
    blt x22, x28, L13
L10:
    .option push
    .option rvc
    c.xor x14, x11
    .option pop
L11:
    beq x28, x24, L14
L12:
    lhu x3, 344(x9)
L13:
    blt x23, x14, L15
L14:
    sh x28, 1604(x8)
L15:
    .option push
    .option rvc
    c.lw x10, 52(x8)
    .option pop
L16:
    .option push
    .option rvc
    c.and x13, x13
    .option pop
L17:
    .option push
    .option rvc
    c.and x14, x8
    .option pop
L18:
    sb x14, 1228(x9)
L19:
    lh x31, 1634(x8)
L20:
    call leaf0
L21:
    .option push
    .option rvc
    c.beqz x13, L22
    .option pop
L22:
    xori x5, x13, -536
L23:
    and x20, x25, x19
L24:
    .option push
    .option rvc
    c.addi x15, -6
    .option pop
L25:
    .option push
    .option rvc
    c.beqz x14, L28
    .option pop
L26:
    .option push
    .option rvc
    c.addi x17, -23
    .option pop
L27:
    srli x12, x26, 27
L28:
    la x30, L31
    jr x30
L29:
    remu x15, x17, x17
L30:
    lw x11, 1508(x9)
L31:
    .option push
    .option rvc
    c.beqz x12, L34
    .option pop
L32:
    jal x0, L34
L33:
    .option push
    .option rvc
    c.slli x11, 18
    .option pop
L34:
    bne x23, x15, L35
L35:
    sh x11, 410(x8)
L36:
    .option push
    .option rvc
    c.sw x13, 48(x9)
    .option pop
L37:
    slti x17, x11, 617
L38:
    .option push
    .option rvc
    c.j L39
    .option pop
L39:
    bne x17, x22, L41
L40:
    .option push
    .option rvc
    c.srai x14, 18
    .option pop
L41:
    andi x15, x14, -304
L42:
    sw x14, 692(x9)
L43:
    srli x18, x17, 6
L44:
    ori x30, x15, -1109
L45:
    call leaf0
L46:
    .option push
    .option rvc
    c.sw x12, 20(x8)
    .option pop
L47:
    .option push
    .option rvc
    c.slli x6, 15
    .option pop
L48:
    jal x0, L49
L49:
    beq x6, x30, L50
L50:
    sltu x28, x6, x18
L51:
    bge x22, x14, L55
L52:
    sw x6, 204(x9)
L53:
    xor x5, x15, x6
L54:
    jal x0, L57
L55:
    sltu x13, x22, x20
L56:
    or x19, x13, x5
L57:
    sltiu x19, x17, 465
L58:
    lui x14, 0x7ddfc
L59:
    .option push
    .option rvc
    c.sub x10, x11
    .option pop
L60:
    .option push
    .option rvc
    c.beqz x15, L64
    .option pop
L61:
    slti x7, x16, 1992
L62:
    sltiu x7, x14, -629
L63:
    la x14, L65
    jr x14
L64:
    lui x11, 0x488a5
L65:
    sw x30, 1680(x8)
L66:
    lhu x10, 612(x8)
L67:
    xori x22, x10, 1611
L68:
    slt x3, x10, x10
L69:
    beq x22, x10, L73
L70:
    xor x3, x22, x3
L71:
    sra x26, x25, x12
L72:
    .option push
    .option rvc
    c.add x22, x27
    .option pop
L73:
    lb x29, 98(x9)
L74:
    lhu x11, 1046(x9)
L75:
    srai x6, x22, 29
L76:
    jal x0, L79
L77:
    or x17, x28, x4
L78:
    divu x5, x17, x17
L79:
    beq x7, x24, L80
L80:
    bne x17, x18, L81
L81:
    .option push
    .option rvc
    c.and x13, x9
    .option pop
L82:
    call leaf0
L83:
    .option push
    .option rvc
    c.sub x15, x8
    .option pop
L84:
    slt x15, x15, x5
L85:
    lbu x7, 423(x8)
L86:
    lbu x31, 1199(x9)
L87:
    mulhsu x23, x7, x31
L88:
    beq x3, x7, L90
L89:
    and x26, x31, x31
L90:
    .option push
    .option rvc
    c.sub x13, x15
    .option pop
L91:
    divu x20, x26, x23
L92:
    slli x28, x20, 17
L93:
    jal x0, L96
L94:
    la x24, L96
    jr x24
L95:
    bgeu x14, x19, L99
L96:
    sw x28, 1076(x8)
L97:
    sw x28, 1760(x9)
L98:
    mulh x3, x20, x20
L99:
    .option push
    .option rvc
    c.srai x13, 5
    .option pop
L100:
    bltu x3, x18, L102
L101:
    .option push
    .option rvc
    c.bnez x13, L104
    .option pop
L102:
    slti x13, x24, 1413
L103:
    and x13, x13, x17
L104:
    .option push
    .option rvc
    c.lw x12, 52(x8)
    .option pop
L105:
    slt x12, x19, x13
L106:
    srai x17, x13, 14
L107:
    lui x12, 0x847d2
L108:
    call leaf1
L109:
    bltu x17, x12, L110
L110:
    .option push
    .option rvc
    c.beqz x14, L112
    .option pop
L111:
    .option push
    .option rvc
    c.andi x12, -14
    .option pop
L112:
    .option push
    .option rvc
    c.mv x27, x7
    .option pop
L113:
    .option push
    .option rvc
    c.slli x12, 4
    .option pop
L114:
    div x10, x12, x27
L115:
    addi x21, x11, -1764
L116:
    blt x12, x21, L120
L117:
    .option push
    .option rvc
    c.xor x11, x9
    .option pop
L118:
    la x31, L119
    jr x31
L119:
    slli x23, x21, 16
L120:
    sub x23, x23, x15
L121:
    and x3, x29, x30
L122:
    .option push
    .option rvc
    c.srai x13, 18
    .option pop
L123:
    xor x4, x4, x23
L124:
    call leaf0
L125:
    .option push
    .option rvc
    c.add x7, x3
    .option pop
L126:
    mulhu x25, x17, x4
L127:
    lw x23, 1204(x8)
L128:
    slt x11, x4, x22
L129:
    rem x29, x5, x28
L130:
    sub x29, x29, x0
L131:
    .option push
    .option rvc
    c.lw x12, 92(x9)
    .option pop
L132:
    srli x12, x17, 28
L133:
    lbu x14, 1639(x8)
L134:
    xor x26, x14, x12
L135:
    or x17, x26, x14
L136:
    call leaf3
L137:
    srli x31, x14, 1
L138:
    la x10, L141
    jr x10
L139:
    sll x10, x31, x10
L140:
    blt x10, x21, L143
L141:
    lhu x15, 648(x8)
L142:
    blt x10, x17, L143
L143:
    beq x10, x10, L144
L144:
    bgeu x10, x10, L147
L145:
    lw x12, 300(x8)
L146:
    lhu x28, 1568(x8)
L147:
    .option push
    .option rvc
    c.lw x11, 68(x8)
    .option pop
L148:
    srai x11, x0, 4
L149:
    .option push
    .option rvc
    c.lw x11, 108(x8)
    .option pop
L150:
    .option push
    .option rvc
    c.xor x11, x14
    .option pop
L151:
    sh x22, 926(x8)
L152:
    jal x0, L153
L153:
    div x20, x11, x29
L154:
    srai x20, x23, 27
L155:
    .option push
    .option rvc
    c.bnez x15, L159
    .option pop
L156:
    mul x29, x20, x11
L157:
    .option push
    .option rvc
    c.lw x14, 104(x9)
    .option pop
L158:
    .option push
    .option rvc
    c.srai x12, 19
    .option pop
L159:
    and x28, x12, x12
L160:
    sw x14, 860(x8)
L161:
    .option push
    .option rvc
    c.j L164
    .option pop
L162:
    add x20, x12, x12
L163:
    beq x20, x20, L167
L164:
    la x16, L166
    jr x16
L165:
    bge x28, x20, L168
L166:
    rem x17, x20, x20
L167:
    mulh x6, x17, x12
L168:
    sub x6, x16, x6
L169:
    .option push
    .option rvc
    c.lw x12, 52(x8)
    .option pop
L170:
    andi x28, x26, 1389
L171:
    xor x25, x6, x30
L172:
    sra x25, x12, x28
L173:
    .option push
    .option rvc
    c.beqz x11, L174
    .option pop
L174:
    .option push
    .option rvc
    c.lw x15, 72(x9)
    .option pop
L175:
    jal x0, L178
L176:
    beq x25, x27, L179
L177:
    srli x13, x15, 14
L178:
    rem x4, x15, x25
L179:
    sh x15, 552(x8)
L180:
    sra x10, x13, x4
L181:
    remu x25, x10, x13
L182:
    bge x25, x25, L184
L183:
    mulhu x26, x4, x4
L184:
    srai x29, x25, 27
L185:
    sltu x15, x25, x25
L186:
    slli x15, x29, 22
L187:
    lui x15, 0x279db
L188:
    slti x5, x15, -1641
L189:
    or x6, x15, x15
L190:
    .option push
    .option rvc
    c.srai x14, 24
    .option pop
L191:
    call leaf2
L192:
    .option push
    .option rvc
    c.srai x14, 19
    .option pop
L193:
    .option push
    .option rvc
    c.or x11, x8
    .option pop
L194:
    lw x10, 1228(x8)
L195:
    slti x13, x11, 171
L196:
    .option push
    .option rvc
    c.or x10, x11
    .option pop
L197:
    .option push
    .option rvc
    c.lw x13, 4(x9)
    .option pop
L198:
    mulhsu x30, x13, x13
L199:
    blt x13, x17, L202
L200:
    slti x3, x10, -1981
L201:
    .option push
    .option rvc
    c.j L204
    .option pop
L202:
    mulh x16, x30, x30
L203:
    .option push
    .option rvc
    c.srli x13, 15
    .option pop
L204:
    beq x3, x16, L205
L205:
    sb x30, 1678(x9)
L206:
    .option push
    .option rvc
    c.lw x10, 88(x8)
    .option pop
L207:
    bgeu x16, x29, L210
L208:
    .option push
    .option rvc
    c.j L211
    .option pop
L209:
    .option push
    .option rvc
    c.slli x15, 15
    .option pop
L210:
    bltu x10, x21, L212
L211:
    srli x3, x29, 7
L212:
    .option push
    .option rvc
    c.add x10, x17
    .option pop
L213:
    .option push
    .option rvc
    c.add x15, x6
    .option pop
L214:
    sb x3, 756(x9)
L215:
    mulhu x13, x10, x3
L216:
    .option push
    .option rvc
    c.bnez x10, L218
    .option pop
L217:
    bge x26, x15, L218
L218:
    jal x0, L219
L219:
    .option push
    .option rvc
    c.bnez x15, L222
    .option pop
L220:
    mulhu x18, x15, x22
L221:
    .option push
    .option rvc
    c.j L224
    .option pop
L222:
    .option push
    .option rvc
    c.lw x14, 40(x8)
    .option pop
L223:
    or x24, x21, x27
L224:
    lb x6, 815(x8)
L225:
    sh x14, 182(x8)
L226:
    bne x3, x14, L227
L227:
    .option push
    .option rvc
    c.andi x11, 21
    .option pop
L228:
    la x31, L231
    jr x31
L229:
    srli x27, x30, 26
L230:
    .option push
    .option rvc
    c.or x12, x13
    .option pop
L231:
    .option push
    .option rvc
    c.mv x10, x13
    .option pop
L232:
    blt x13, x12, L233
L233:
    .option push
    .option rvc
    c.srli x10, 15
    .option pop
L234:
    call leaf2
L235:
    sltu x23, x10, x12
L236:
    or x23, x23, x10
L237:
    rem x22, x23, x23
L238:
    srl x31, x22, x17
L239:
    and x11, x23, x23
L240:
    mul x19, x22, x22
L241:
    sll x6, x19, x25
L242:
    bltu x6, x27, L244
L243:
    srai x27, x11, 16
L244:
    sltu x25, x6, x27
L245:
    srai x18, x27, 17
L246:
    .option push
    .option rvc
    c.xor x11, x11
    .option pop
L247:
    add x15, x18, x22
L248:
    .option push
    .option rvc
    c.j L249
    .option pop
L249:
    rem x21, x11, x24
L250:
    .option push
    .option rvc
    c.and x15, x13
    .option pop
L251:
    beq x15, x15, L252
L252:
    bltu x15, x21, L255
L253:
    blt x15, x21, L256
L254:
    sll x15, x24, x21
L255:
    sh x30, 800(x9)
L256:
    addi x15, x15, -1222
L257:
    call leaf0
L258:
    sb x0, 1835(x8)
L259:
    .option push
    .option rvc
    c.lw x12, 0(x9)
    .option pop
L260:
    .option push
    .option rvc
    c.mv x12, x23
    .option pop
L261:
    slt x16, x12, x0
L262:
    or x23, x13, x17
L263:
    .option push
    .option rvc
    c.beqz x12, L264
    .option pop
L264:
    .option push
    .option rvc
    c.mv x25, x14
    .option pop
L265:
    xor x30, x4, x14
L266:
    la x5, L269
    jr x5
L267:
    lbu x4, 1760(x9)
L268:
    .option push
    .option rvc
    c.and x12, x10
    .option pop
L269:
    .option push
    .option rvc
    c.mv x12, x22
    .option pop
L270:
    lhu x12, 1992(x9)
L271:
    sltu x16, x12, x12
L272:
    call leaf2
L273:
    call leaf2
L274:
    addi x22, x12, -1784
L275:
    sub x19, x22, x12
L276:
    sll x26, x16, x16
L277:
    .option push
    .option rvc
    c.sw x12, 120(x9)
    .option pop
L278:
    sub x27, x23, x0
L279:
    lh x27, 1324(x9)
L280:
    .option push
    .option rvc
    c.sw x14, 120(x9)
    .option pop
L281:
    remu x14, x10, x26
L282:
    .option push
    .option rvc
    c.sw x12, 64(x9)
    .option pop
L283:
    addi x19, x19, 864
L284:
    sll x19, x25, x14
L285:
    addi x3, x14, -1606
L286:
    .option push
    .option rvc
    c.slli x30, 27
    .option pop
L287:
    blt x19, x19, L289
L288:
    sll x29, x19, x10
L289:
    lbu x21, 601(x9)
L290:
    la x11, L291
    jr x11
L291:
    .option push
    .option rvc
    c.add x11, x24
    .option pop
L292:
    srl x16, x21, x11
L293:
    slti x16, x16, -849
L294:
    .option push
    .option rvc
    c.sub x14, x15
    .option pop
L295:
    .option push
    .option rvc
    c.srli x12, 4
    .option pop
L296:
    blt x25, x16, L299
L297:
    slti x12, x12, -1604
L298:
    lhu x5, 598(x8)
L299:
    slli x5, x0, 1
L300:
    sltiu x20, x24, -1976
L301:
    slt x12, x20, x5
L302:
    la x19, L305
    jr x19
L303:
    sub x11, x19, x19
L304:
    sub x11, x19, x7
L305:
    .option push
    .option rvc
    c.add x16, x4
    .option pop
L306:
    or x28, x26, x16
L307:
    mulh x21, x30, x14
L308:
    .option push
    .option rvc
    c.add x21, x28
    .option pop
L309:
    sll x17, x28, x17
L310:
    srli x29, x10, 7
L311:
    blt x16, x17, L314
L312:
    .option push
    .option rvc
    c.or x12, x9
    .option pop
L313:
    sltu x25, x17, x7
L314:
    lhu x13, 162(x8)
L315:
    ori x13, x25, 489
L316:
    sra x13, x0, x13
L317:
    addi x16, x11, 868
L318:
    .option push
    .option rvc
    c.lw x10, 92(x9)
    .option pop
L319:
    xor x10, x27, x11
L320:
    bge x10, x10, L323
L321:
    mul x7, x10, x16
L322:
    sltu x18, x10, x0
L323:
    bge x7, x18, L327
L324:
    and x4, x18, x7
L325:
    bgeu x11, x7, L326
L326:
    lhu x31, 1176(x9)
L327:
    lb x22, 647(x8)
L328:
    sll x26, x31, x22
L329:
    div x5, x30, x22
L330:
    sltiu x13, x5, 634
L331:
    bge x13, x26, L334
L332:
    srl x20, x11, x26
L333:
    lhu x20, 660(x9)
L334:
    sltu x20, x11, x20
L335:
    la x4, L336
    jr x4
L336:
    mulhu x20, x4, x20
L337:
    mulhsu x22, x4, x4
L338:
    .option push
    .option rvc
    c.bnez x10, L342
    .option pop
L339:
    bge x4, x14, L342
L340:
    blt x22, x22, L344
L341:
    call leaf2
L342:
    call leaf1
L343:
    lw x24, 1176(x9)
L344:
    srai x24, x22, 29
L345:
    sltiu x27, x22, 476
L346:
    .option push
    .option rvc
    c.xor x14, x14
    .option pop
L347:
    .option push
    .option rvc
    c.sw x12, 52(x9)
    .option pop
L348:
    sw x24, 240(x8)
L349:
    .option push
    .option rvc
    c.sw x13, 112(x8)
    .option pop
L350:
    bne x24, x24, L354
L351:
    .option push
    .option rvc
    c.xor x13, x8
    .option pop
L352:
    .option push
    .option rvc
    c.sw x14, 48(x8)
    .option pop
L353:
    .option push
    .option rvc
    c.or x11, x14
    .option pop
L354:
    .option push
    .option rvc
    c.beqz x14, L357
    .option pop
L355:
    srai x28, x13, 28
L356:
    sra x28, x11, x13
L357:
    .option push
    .option rvc
    c.or x12, x9
    .option pop
L358:
    lui x30, 0x6ea77
L359:
    jal x0, L362
L360:
    add x17, x12, x12
L361:
    .option push
    .option rvc
    c.xor x12, x14
    .option pop
L362:
    sw x10, 1736(x9)
L363:
    and x31, x30, x17
L364:
    .option push
    .option rvc
    c.srai x12, 18
    .option pop
L365:
    divu x22, x31, x12
L366:
    .option push
    .option rvc
    c.j L367
    .option pop
L367:
    xori x3, x12, -1544
L368:
    .option push
    .option rvc
    c.and x12, x8
    .option pop
L369:
    .option push
    .option rvc
    c.j L371
    .option pop
L370:
    mulhsu x29, x22, x16
L371:
    lb x15, 134(x8)
L372:
    .option push
    .option rvc
    c.andi x15, 5
    .option pop
L373:
    srl x10, x6, x29
L374:
    mulhsu x21, x15, x15
L375:
    la x11, L376
    jr x11
L376:
    ori x21, x7, -1067
L377:
    sll x3, x28, x15
L378:
    .option push
    .option rvc
    c.mv x20, x12
    .option pop
L379:
    lh x23, 272(x8)
L380:
    la x16, L381
    jr x16
L381:
    div x21, x16, x17
L382:
    .option push
    .option rvc
    c.add x27, x28
    .option pop
L383:
    jal x0, L384
L384:
    slt x17, x27, x29
L385:
    .option push
    .option rvc
    c.xor x11, x9
    .option pop
L386:
    .option push
    .option rvc
    c.srai x13, 12
    .option pop
L387:
    .option push
    .option rvc
    c.and x11, x13
    .option pop
L388:
    srl x11, x11, x11
L389:
    .option push
    .option rvc
    c.bnez x13, L390
    .option pop
L390:
    sll x11, x29, x13
L391:
    .option push
    .option rvc
    c.andi x12, 14
    .option pop
L392:
    andi x7, x12, -1892
L393:
    add x21, x11, x12
L394:
    slli x21, x22, 26
L395:
    .option push
    .option rvc
    c.andi x10, 8
    .option pop
L396:
    sltiu x11, x21, -1183
L397:
    andi x11, x10, -128
L398:
    .option push
    .option rvc
    c.addi x22, -13
    .option pop
L399:
    .option push
    .option rvc
    c.addi x3, -15
    .option pop
L400:
    .option push
    .option rvc
    c.j L402
    .option pop
L401:
    sltiu x13, x20, 1569
L402:
    sb x13, 605(x9)
L403:
    .option push
    .option rvc
    c.srai x15, 13
    .option pop
L404:
    rem x15, x3, x15
L405:
    andi x22, x13, 485
L406:
    .option push
    .option rvc
    c.beqz x13, L408
    .option pop
L407:
    bltu x22, x15, L411
L408:
    la x11, L411
    jr x11
L409:
    blt x22, x21, L410
L410:
    rem x27, x15, x15
L411:
    lh x15, 1250(x9)
L412:
    lb x15, 347(x8)
L413:
    slt x11, x15, x15
L414:
    sltu x5, x15, x15
L415:
    .option push
    .option rvc
    c.beqz x13, L418
    .option pop
L416:
    sb x5, 864(x9)
L417:
    addi x18, x31, 1469
L418:
    .option push
    .option rvc
    c.and x11, x12
    .option pop
L419:
    sltiu x12, x18, 588
L420:
    srai x13, x11, 0
L421:
    bne x27, x26, L424
L422:
    srli x20, x13, 8
L423:
    .option push
    .option rvc
    c.sw x11, 108(x9)
    .option pop
L424:
    lb x6, 496(x8)
L425:
    sltu x31, x24, x13
L426:
    rem x24, x7, x31
L427:
    .option push
    .option rvc
    c.li x13, -2
    .option pop
L428:
    .option push
    .option rvc
    c.lw x11, 24(x9)
    .option pop
L429:
    lw x6, 1148(x9)
L430:
    beq x6, x11, L434
L431:
    ori x31, x22, 1158
L432:
    beq x31, x31, L433
L433:
    .option push
    .option rvc
    c.j L434
    .option pop
L434:
    andi x5, x31, 464
L435:
    sw x25, 1752(x9)
L436:
    .option push
    .option rvc
    c.sub x11, x13
    .option pop
L437:
    la x29, L440
    jr x29
L438:
    div x23, x14, x15
L439:
    or x11, x23, x5
L440:
    lui x11, 0xc5ab7
L441:
    .option push
    .option rvc
    c.j L442
    .option pop
L442:
    .option push
    .option rvc
    c.or x12, x11
    .option pop
L443:
    bgeu x12, x12, L446
L444:
    slt x6, x11, x19
L445:
    or x13, x12, x13
L446:
    add x15, x0, x4
L447:
    .option push
    .option rvc
    c.slli x15, 22
    .option pop
L448:
    .option push
    .option rvc
    c.beqz x14, L450
    .option pop
L449:
    sb x22, 2002(x8)
L450:
    slt x15, x3, x15
L451:
    andi x22, x15, -452
L452:
    slt x5, x15, x15
L453:
    srl x15, x15, x5
L454:
    add x30, x28, x20
L455:
    ori x23, x5, 1143
L456:
    srl x22, x21, x15
L457:
    lb x10, 180(x8)
L458:
    slti x18, x10, -1723
L459:
    .option push
    .option rvc
    c.mv x19, x31
    .option pop
L460:
    bgeu x19, x18, L461
L461:
    .option push
    .option rvc
    c.lw x14, 92(x9)
    .option pop
L462:
    slti x23, x16, 1116
L463:
    andi x23, x19, 774
L464:
    .option push
    .option rvc
    c.srli x13, 16
    .option pop
L465:
    jal x0, L468
L466:
    call leaf1
L467:
    .option push
    .option rvc
    c.sub x15, x11
    .option pop
L468:
    srai x15, x0, 21
L469:
    srli x15, x20, 24
L470:
    lbu x15, 531(x8)
L471:
    ori x16, x15, -1385
L472:
    .option push
    .option rvc
    c.xor x10, x9
    .option pop
L473:
    lw x10, 120(x8)
L474:
    slt x15, x16, x3
L475:
    sltiu x15, x27, -1574
L476:
    lhu x5, 2034(x9)
L477:
    .option push
    .option rvc
    c.mv x5, x15
    .option pop
L478:
    lw x31, 1712(x8)
L479:
    call leaf3
L480:
    srl x3, x5, x5
L481:
    slli x21, x31, 10
L482:
    bge x14, x27, L484
L483:
    .option push
    .option rvc
    c.or x12, x8
    .option pop
L484:
    lbu x5, 41(x8)
L485:
    ori x10, x21, 19
L486:
    beq x10, x5, L487
L487:
    lw x21, 116(x9)
L488:
    .option push
    .option rvc
    c.andi x13, -6
    .option pop
L489:
    slli x13, x17, 18
L490:
    bge x21, x23, L494
L491:
    add x30, x13, x5
L492:
    la x10, L495
    jr x10
L493:
    andi x21, x30, -139
L494:
    .option push
    .option rvc
    c.j L497
    .option pop
L495:
    and x22, x18, x30
L496:
    and x24, x21, x10
L497:
    beq x24, x0, L501
L498:
    lhu x24, 186(x9)
L499:
    sra x26, x22, x22
L500:
    sub x7, x19, x24
L501:
    mul x26, x17, x14
L502:
    bge x26, x15, L503
L503:
    jal x0, L506
L504:
    mul x6, x26, x26
L505:
    .option push
    .option rvc
    c.andi x10, -17
    .option pop
L506:
    srai x4, x6, 11
L507:
    slti x10, x6, 1318
L508:
    bltu x24, x10, L512
L509:
    srai x19, x18, 9
L510:
    .option push
    .option rvc
    c.sub x15, x12
    .option pop
L511:
    lui x17, 0xfa751
L512:
    div x13, x19, x17
L513:
    call leaf0
L514:
    bne x13, x13, L515
L515:
    addi x7, x13, -1690
L516:
    .option push
    .option rvc
    c.bnez x14, L517
    .option pop
L517:
    lhu x10, 1098(x8)
L518:
    .option push
    .option rvc
    c.srli x14, 13
    .option pop
L519:
    .option push
    .option rvc
    c.lw x10, 16(x9)
    .option pop
L520:
    call leaf2
L521:
    add x30, x22, x10
L522:
    or x28, x14, x21
L523:
    call leaf2
L524:
    .option push
    .option rvc
    c.bnez x15, L528
    .option pop
L525:
    xor x28, x11, x10
L526:
    xori x18, x20, 891
L527:
    .option push
    .option rvc
    c.sw x10, 112(x9)
    .option pop
L528:
    srai x12, x18, 14
L529:
    .option push
    .option rvc
    c.slli x20, 25
    .option pop
L530:
    sb x12, 185(x9)
L531:
    srl x30, x18, x18
L532:
    sll x7, x15, x20
L533:
    sra x7, x24, x30
L534:
    call leaf1
L535:
    div x16, x12, x30
L536:
    mulhu x26, x16, x15
L537:
    bgeu x16, x13, L540
L538:
    bge x16, x29, L539
L539:
    sltu x22, x26, x26
L540:
    .option push
    .option rvc
    c.slli x24, 1
    .option pop
L541:
    sltu x18, x22, x17
L542:
    jal x0, L545
L543:
    .option push
    .option rvc
    c.j L546
    .option pop
L544:
    lbu x13, 600(x8)
L545:
    bge x18, x13, L548
L546:
    lui x14, 0x87426
L547:
    sll x26, x13, x18
L548:
    bge x13, x14, L552
L549:
    addi x26, x26, 605
L550:
    sll x26, x14, x26
L551:
    and x11, x28, x26
L552:
    bne x26, x26, L556
L553:
    mulh x15, x26, x4
L554:
    .option push
    .option rvc
    c.srli x14, 16
    .option pop
L555:
    sw x0, 1628(x8)
L556:
    .option push
    .option rvc
    c.lw x15, 124(x8)
    .option pop
L557:
    .option push
    .option rvc
    c.or x10, x13
    .option pop
L558:
    sub x6, x15, x27
L559:
    and x22, x22, x6
L560:
    addi x24, x15, -1255
L561:
    mulh x23, x6, x25
L562:
    mulhu x29, x26, x23
L563:
    lw x17, 1512(x8)
L564:
    lhu x17, 454(x8)
L565:
    .option push
    .option rvc
    c.sub x15, x15
    .option pop
L566:
    slti x27, x12, 347
L567:
    sltiu x11, x15, -255
L568:
    lh x28, 446(x8)
L569:
    .option push
    .option rvc
    c.mv x24, x25
    .option pop
L570:
    or x28, x17, x24
L571:
    .option push
    .option rvc
    c.or x12, x14
    .option pop
L572:
    .option push
    .option rvc
    c.and x12, x13
    .option pop
L573:
    bne x16, x12, L576
L574:
    sra x31, x12, x12
L575:
    remu x16, x31, x18
L576:
    call leaf3
L577:
    blt x5, x10, L581
L578:
    divu x16, x12, x31
L579:
    lb x17, 1759(x8)
L580:
    sltu x10, x16, x16
L581:
    .option push
    .option rvc
    c.xor x10, x12
    .option pop
L582:
    and x31, x17, x10
L583:
    ori x13, x10, -767
L584:
    .option push
    .option rvc
    c.beqz x11, L586
    .option pop
L585:
    sh x10, 1108(x8)
L586:
    lb x13, 417(x9)
L587:
    lui x7, 0x84e0e
L588:
    call leaf2
L589:
    la x21, L591
    jr x21
L590:
    srli x22, x13, 14
L591:
    sh x7, 752(x9)
L592:
    sw x22, 1368(x9)
L593:
    sltiu x19, x19, -725
L594:
    lhu x20, 936(x9)
L595:
    lhu x6, 1246(x8)
L596:
    bge x19, x20, L597
L597:
    rem x11, x19, x19
L598:
    .option push
    .option rvc
    c.xor x15, x15
    .option pop
L599:
    slli x20, x31, 1
L600:
    .option push
    .option rvc
    c.or x14, x10
    .option pop
L601:
    lb x22, 1060(x9)
L602:
    sw x7, 72(x8)
L603:
    .option push
    .option rvc
    c.andi x11, -10
    .option pop
L604:
    andi x16, x11, 1093
L605:
    xori x21, x11, -665
L606:
    la x25, L608
    jr x25
L607:
    remu x12, x30, x23
L608:
    mulhu x12, x21, x29
L609:
    ori x31, x12, 1308
L610:
    sw x28, 1916(x8)
L611:
    .option push
    .option rvc
    c.andi x13, -8
    .option pop
L612:
    blt x13, x31, L613
L613:
    .option push
    .option rvc
    c.bnez x12, L614
    .option pop
L614:
    div x11, x25, x31
L615:
    call leaf0
L616:
    call leaf1
L617:
    lw x21, 544(x9)
L618:
    jal x0, L620
L619:
    mulhu x30, x0, x11
L620:
    .option push
    .option rvc
    c.j L622
    .option pop
L621:
    xori x3, x11, 1523
L622:
    sra x3, x7, x16
L623:
    .option push
    .option rvc
    c.lw x13, 36(x8)
    .option pop
L624:
    sltiu x13, x13, -1094
L625:
    xor x13, x13, x3
L626:
    .option push
    .option rvc
    c.andi x12, 23
    .option pop
L627:
    rem x20, x13, x16
L628:
    xor x20, x20, x20
L629:
    la x30, L630
    jr x30
L630:
    sh x24, 1648(x8)
L631:
    call leaf1
L632:
    lhu x5, 1480(x9)
L633:
    jal x0, L635
L634:
    srai x27, x30, 28
L635:
    ori x26, x27, 854
L636:
    bge x26, x5, L640
L637:
    sll x11, x27, x5
L638:
    jal x0, L640
L639:
    .option push
    .option rvc
    c.andi x10, -17
    .option pop
L640:
    and x23, x26, x10
L641:
    andi x27, x11, -1134
L642:
    .option push
    .option rvc
    c.sw x13, 60(x9)
    .option pop
L643:
    .option push
    .option rvc
    c.mv x16, x20
    .option pop
L644:
    lh x26, 1158(x9)
L645:
    la x12, L648
    jr x12
L646:
    .option push
    .option rvc
    c.li x16, 3
    .option pop
L647:
    lb x16, 388(x8)
L648:
    srai x12, x22, 26
L649:
    srai x5, x25, 9
L650:
    bne x16, x12, L652
L651:
    beq x16, x16, L655
L652:
    lbu x17, 1382(x9)
L653:
    xor x17, x23, x25
L654:
    sub x15, x12, x17
L655:
    sra x19, x17, x17
L656:
    .option push
    .option rvc
    c.andi x12, -29
    .option pop
L657:
    remu x25, x19, x18
L658:
    sh x19, 1728(x9)
L659:
    addi x16, x12, 1994
L660:
    mulh x16, x25, x25
L661:
    mulhsu x7, x27, x18
L662:
    .option push
    .option rvc
    c.beqz x14, L664
    .option pop
L663:
    lbu x3, 616(x9)
L664:
    rem x11, x26, x7
L665:
    bge x3, x26, L668
L666:
    lbu x6, 1777(x9)
L667:
    call leaf3
L668:
    jal x0, L671
L669:
    .option push
    .option rvc
    c.lw x11, 80(x8)
    .option pop
L670:
    xori x7, x11, 1468
L671:
    sltu x17, x30, x12
L672:
    and x18, x7, x11
L673:
    lh x21, 1834(x8)
L674:
    .option push
    .option rvc
    c.or x12, x11
    .option pop
L675:
    lw x30, 2016(x9)
L676:
    .option push
    .option rvc
    c.and x11, x14
    .option pop
L677:
    ori x5, x21, 722
L678:
    .option push
    .option rvc
    c.j L679
    .option pop
L679:
    sra x5, x5, x13
L680:
    sh x31, 1104(x8)
L681:
    .option push
    .option rvc
    c.beqz x13, L685
    .option pop
L682:
    sltiu x15, x5, 1819
L683:
    sra x22, x5, x6
L684:
    lw x7, 1840(x8)
L685:
    jal x0, L687
L686:
    .option push
    .option rvc
    c.j L687
    .option pop
L687:
    .option push
    .option rvc
    c.srli x15, 20
    .option pop
L688:
    lui x10, 0xa92a1
L689:
    blt x10, x15, L691
L690:
    bltu x21, x30, L694
L691:
    ori x7, x15, -597
L692:
    xori x7, x30, -918
L693:
    .option push
    .option rvc
    c.sub x15, x8
    .option pop
L694:
    rem x4, x7, x7
L695:
    call leaf2
L696:
    sb x15, 445(x8)
L697:
    .option push
    .option rvc
    c.srai x11, 2
    .option pop
L698:
    .option push
    .option rvc
    c.sw x12, 124(x9)
    .option pop
L699:
    andi x31, x24, 1174
L700:
    add x4, x31, x31
L701:
    sltiu x26, x26, 863
L702:
    call leaf3
L703:
    sra x4, x21, x3
L704:
    lui x11, 0x22e75
L705:
    bltu x26, x24, L707
L706:
    and x3, x11, x11
L707:
    .option push
    .option rvc
    c.bnez x15, L710
    .option pop
L708:
    call leaf3
L709:
    .option push
    .option rvc
    c.li x3, 26
    .option pop
L710:
    ori x19, x10, -53
L711:
    call leaf0
L712:
    call leaf1
L713:
    lbu x19, 1670(x8)
L714:
    xor x14, x19, x3
L715:
    sb x6, 818(x8)
L716:
    srli x20, x3, 18
L717:
    .option push
    .option rvc
    c.add x22, x20
    .option pop
L718:
    bltu x7, x14, L720
L719:
    or x11, x22, x5
L720:
    .option push
    .option rvc
    c.andi x13, 20
    .option pop
L721:
    jal x0, L724
L722:
    sw x22, 80(x9)
L723:
    srai x15, x6, 26
L724:
    or x31, x11, x17
L725:
    xori x14, x26, -3
L726:
    andi x29, x16, -784
L727:
    .option push
    .option rvc
    c.xor x15, x9
    .option pop
L728:
    jal x0, L729
L729:
    or x5, x14, x14
L730:
    srli x16, x31, 22
L731:
    divu x6, x16, x3
L732:
    .option push
    .option rvc
    c.slli x6, 27
    .option pop
L733:
    bge x16, x6, L737
L734:
    lhu x6, 1046(x8)
L735:
    sub x7, x18, x6
L736:
    xor x7, x7, x6
L737:
    srl x21, x6, x20
L738:
    call leaf0
L739:
    .option push
    .option rvc
    c.andi x10, 5
    .option pop
L740:
    sh x24, 54(x9)
L741:
    slt x10, x7, x21
L742:
    and x10, x21, x21
L743:
    .option push
    .option rvc
    c.srai x10, 27
    .option pop
L744:
    .option push
    .option rvc
    c.srli x13, 11
    .option pop
L745:
    la x21, L746
    jr x21
L746:
    xori x7, x0, 931
L747:
    bne x7, x13, L749
L748:
    div x20, x28, x21
L749:
    .option push
    .option rvc
    c.and x11, x8
    .option pop
L750:
    div x4, x27, x7
L751:
    sltiu x27, x11, -861
L752:
    .option push
    .option rvc
    c.mv x5, x12
    .option pop
L753:
    divu x24, x27, x14
L754:
    sltiu x19, x5, 1932
L755:
    bltu x19, x24, L759
L756:
    sltiu x21, x5, 1631
L757:
    and x13, x11, x15
L758:
    .option push
    .option rvc
    c.addi x11, -31
    .option pop
L759:
    call leaf2
L760:
    .option push
    .option rvc
    c.slli x31, 14
    .option pop
L761:
    .option push
    .option rvc
    c.xor x15, x15
    .option pop
L762:
    addi x28, x11, -1158
L763:
    sll x20, x15, x15
L764:
    sra x12, x3, x31
L765:
    sra x26, x14, x28
L766:
    jal x0, L769
L767:
    sb x12, 944(x9)
L768:
    .option push
    .option rvc
    c.add x15, x16
    .option pop
L769:
    sra x20, x7, x5
L770:
    .option push
    .option rvc
    c.j L772
    .option pop
L771:
    .option push
    .option rvc
    c.sw x15, 68(x9)
    .option pop
L772:
    .option push
    .option rvc
    c.sw x13, 32(x8)
    .option pop
L773:
    srl x20, x26, x20
L774:
    lh x6, 166(x8)
L775:
    sh x20, 1398(x9)
L776:
    bge x17, x24, L780
L777:
    slli x7, x15, 17
L778:
    andi x7, x10, -1757
L779:
    .option push
    .option rvc
    c.addi x19, 8
    .option pop
L780:
    la x22, L782
    jr x22
L781:
    sh x22, 116(x8)
L782:
    call leaf3
L783:
    lhu x23, 590(x9)
L784:
    .option push
    .option rvc
    c.lw x14, 36(x8)
    .option pop
L785:
    xori x19, x31, -307
L786:
    bltu x14, x27, L790
L787:
    .option push
    .option rvc
    c.slli x3, 25
    .option pop
L788:
    lh x31, 1652(x9)
L789:
    bne x19, x19, L791
L790:
    .option push
    .option rvc
    c.li x28, 31
    .option pop
L791:
    mulh x21, x17, x31
L792:
    .option push
    .option rvc
    c.or x13, x10
    .option pop
L793:
    .option push
    .option rvc
    c.bnez x10, L795
    .option pop
L794:
    remu x10, x13, x28
L795:
    sw x13, 380(x9)
L796:
    .option push
    .option rvc
    c.sw x11, 72(x9)
    .option pop
L797:
    or x30, x13, x10
L798:
    bne x10, x31, L801
L799:
    call leaf2
L800:
    lw x24, 1616(x8)
L801:
    la x24, L803
    jr x24
L802:
    srl x11, x15, x24
L803:
    addi x14, x24, -1751
L804:
    andi x10, x24, -823
L805:
    .option push
    .option rvc
    c.j L807
    .option pop
L806:
    .option push
    .option rvc
    c.and x14, x10
    .option pop
L807:
    .option push
    .option rvc
    c.slli x22, 31
    .option pop
L808:
    bge x12, x22, L809
L809:
    lbu x6, 1310(x8)
L810:
    sll x6, x6, x6
L811:
    xor x23, x22, x22
L812:
    sub x16, x7, x6
L813:
    lb x16, 477(x8)
L814:
    sll x22, x23, x16
L815:
    slti x11, x6, -677
L816:
    .option push
    .option rvc
    c.mv x5, x29
    .option pop
L817:
    .option push
    .option rvc
    c.or x12, x12
    .option pop
L818:
    lui x17, 0x3c131
L819:
    srli x7, x12, 13
L820:
    lb x26, 1813(x9)
L821:
    .option push
    .option rvc
    c.and x11, x11
    .option pop
L822:
    call leaf3
L823:
    lw x19, 1452(x8)
L824:
    .option push
    .option rvc
    c.add x13, x30
    .option pop
L825:
    sub x18, x12, x13
L826:
    srai x18, x5, 24
L827:
    slt x26, x18, x5
L828:
    sb x18, 968(x8)
L829:
    addi x26, x18, 86
L830:
    .option push
    .option rvc
    c.sub x14, x8
    .option pop
L831:
    sra x14, x14, x26
L832:
    jal x0, L834
L833:
    sw x13, 1460(x9)
L834:
    or x14, x17, x28
L835:
    sll x4, x14, x29
L836:
    call leaf2
L837:
    bgeu x4, x14, L840
L838:
    srli x4, x14, 23
L839:
    sh x4, 1592(x9)
L840:
    .option push
    .option rvc
    c.mv x27, x13
    .option pop
L841:
    .option push
    .option rvc
    c.j L844
    .option pop
L842:
    call leaf2
L843:
    divu x30, x27, x4
L844:
    mulhu x16, x30, x10
L845:
    .option push
    .option rvc
    c.andi x11, -28
    .option pop
L846:
    .option push
    .option rvc
    c.and x14, x15
    .option pop
L847:
    call leaf3
L848:
    sub x11, x16, x11
L849:
    .option push
    .option rvc
    c.srli x11, 26
    .option pop
L850:
    slt x31, x14, x20
L851:
    bne x11, x0, L855
L852:
    la x5, L855
    jr x5
L853:
    sra x5, x5, x5
L854:
    .option push
    .option rvc
    c.beqz x15, L855
    .option pop
L855:
    .option push
    .option rvc
    c.xor x12, x14
    .option pop
L856:
    .option push
    .option rvc
    c.sw x15, 20(x8)
    .option pop
L857:
    lw x26, 476(x9)
L858:
    sh x5, 84(x8)
L859:
    .option push
    .option rvc
    c.li x19, -13
    .option pop
L860:
    .option push
    .option rvc
    c.or x12, x9
    .option pop
L861:
    bgeu x6, x12, L862
L862:
    lw x25, 1988(x9)
L863:
    lh x21, 858(x8)
L864:
    .option push
    .option rvc
    c.slli x4, 5
    .option pop
L865:
    .option push
    .option rvc
    c.srli x10, 12
    .option pop
L866:
    addi x10, x21, 1661
L867:
    sltu x17, x23, x0
L868:
    call leaf0
L869:
    xori x6, x16, 1501
L870:
    sltiu x21, x6, -707
L871:
    xor x18, x17, x0
L872:
    .option push
    .option rvc
    c.add x20, x3
    .option pop
L873:
    call leaf1
L874:
    .option push
    .option rvc
    c.mv x31, x3
    .option pop
L875:
    bne x18, x20, L879
L876:
    lhu x31, 1196(x8)
L877:
    lw x31, 596(x8)
L878:
    .option push
    .option rvc
    c.and x15, x12
    .option pop
L879:
    ori x10, x31, -1324
L880:
    bge x31, x10, L883
L881:
    lb x31, 1663(x9)
L882:
    .option push
    .option rvc
    c.andi x11, 3
    .option pop
L883:
    .option push
    .option rvc
    c.xor x13, x8
    .option pop
L884:
    lw x7, 476(x9)
L885:
    .option push
    .option rvc
    c.sub x13, x11
    .option pop
L886:
    lh x17, 1630(x9)
L887:
    slli x25, x7, 30
L888:
    la x25, L890
    jr x25
L889:
    call leaf2
L890:
    sw x25, 1752(x9)
L891:
    lb x5, 153(x8)
L892:
    or x19, x25, x17
L893:
    .option push
    .option rvc
    c.addi x12, -23
    .option pop
L894:
    slt x18, x14, x23
L895:
    sw x12, 528(x9)
L896:
    call leaf2
L897:
    andi x7, x7, -24
L898:
    remu x7, x13, x18
L899:
    srl x19, x18, x7
L900:
    call leaf0
L901:
    andi x20, x7, -41
L902:
    lw x4, 1856(x8)
L903:
    call leaf3
L904:
    or x13, x11, x15
L905:
    remu x3, x20, x13
L906:
    bne x17, x3, L910
L907:
    xor x30, x12, x26
L908:
    .option push
    .option rvc
    c.add x4, x21
    .option pop
L909:
    sll x4, x29, x30
L910:
    .option push
    .option rvc
    c.and x15, x14
    .option pop
L911:
    .option push
    .option rvc
    c.and x14, x15
    .option pop
L912:
    .option push
    .option rvc
    c.lw x15, 32(x8)
    .option pop
L913:
    xor x3, x14, x25
L914:
    .option push
    .option rvc
    c.xor x13, x12
    .option pop
L915:
    slli x27, x15, 25
L916:
    sltiu x4, x13, -1403
L917:
    call leaf2
L918:
    sra x4, x13, x27
L919:
    srli x12, x31, 29
L920:
    .option push
    .option rvc
    c.li x14, -18
    .option pop
L921:
    xor x14, x29, x12
L922:
    .option push
    .option rvc
    c.slli x14, 27
    .option pop
L923:
    lw x19, 608(x9)
L924:
    lw x6, 640(x8)
L925:
    add x15, x14, x14
L926:
    .option push
    .option rvc
    c.mv x15, x29
    .option pop
L927:
    bge x15, x15, L929
L928:
    andi x18, x0, -717
L929:
    .option push
    .option rvc
    c.mv x18, x28
    .option pop
L930:
    .option push
    .option rvc
    c.sw x11, 32(x9)
    .option pop
L931:
    slti x16, x15, 1746
L932:
    .option push
    .option rvc
    c.sw x11, 8(x9)
    .option pop
L933:
    .option push
    .option rvc
    c.xor x15, x15
    .option pop
L934:
    call leaf1
L935:
    xor x10, x15, x16
L936:
    .option push
    .option rvc
    c.bnez x12, L938
    .option pop
L937:
    lui x7, 0xddcf9
L938:
    lb x19, 1240(x9)
L939:
    lw x3, 1564(x8)
L940:
    slli x4, x3, 0
L941:
    andi x21, x19, -954
L942:
    sb x21, 1294(x9)
L943:
    la x5, L946
    jr x5
L944:
    .option push
    .option rvc
    c.srli x12, 19
    .option pop
L945:
    sh x16, 1016(x8)
L946:
    sltu x20, x12, x15
L947:
    jal x0, L949
L948:
    sll x4, x30, x7
L949:
    blt x4, x4, L950
L950:
    ori x4, x20, 1003
L951:
    bltu x20, x20, L953
L952:
    srai x21, x4, 4
L953:
    bgeu x4, x4, L957
L954:
    .option push
    .option rvc
    c.sw x10, 84(x8)
    .option pop
L955:
    bne x21, x17, L957
L956:
    rem x20, x31, x4
L957:
    bgeu x6, x21, L959
L958:
    sb x4, 1579(x9)
L959:
    jal x0, L960
L960:
    .option push
    .option rvc
    c.andi x12, 8
    .option pop
L961:
    div x12, x7, x21
L962:
    ori x12, x12, -2043
L963:
    divu x22, x4, x21
L964:
    add x29, x12, x22
L965:
    lb x7, 1165(x9)
L966:
    .option push
    .option rvc
    c.and x15, x9
    .option pop
L967:
    blt x7, x29, L969
L968:
    sra x19, x29, x7
L969:
    blt x19, x14, L973
L970:
    ori x6, x7, 601
L971:
    lb x23, 499(x9)
L972:
    slti x13, x6, -122
L973:
    .option push
    .option rvc
    c.mv x15, x12
    .option pop
L974:
    .option push
    .option rvc
    c.li x19, 31
    .option pop
L975:
    sltu x19, x15, x29
L976:
    beq x31, x19, L980
L977:
    srli x24, x19, 13
L978:
    la x11, L981
    jr x11
L979:
    jal x0, L981
L980:
    div x22, x24, x29
L981:
    lui x12, 0x30f33
L982:
    .option push
    .option rvc
    c.xor x12, x12
    .option pop
L983:
    la x21, L985
    jr x21
L984:
    rem x31, x12, x12
L985:
    bltu x31, x12, L989
L986:
    bne x21, x21, L990
L987:
    .option push
    .option rvc
    c.sub x13, x11
    .option pop
L988:
    call leaf2
L989:
    .option push
    .option rvc
    c.addi x13, -10
    .option pop
L990:
    srli x13, x28, 10
L991:
    .option push
    .option rvc
    c.or x15, x8
    .option pop
L992:
    lh x6, 1020(x8)
L993:
    .option push
    .option rvc
    c.bnez x13, L997
    .option pop
L994:
    add x11, x15, x13
L995:
    lh x11, 1120(x9)
L996:
    remu x4, x14, x11
L997:
    lbu x10, 65(x9)
L998:
    rem x18, x25, x4
L999:
    addi x5, x10, -567
L1000:
    blt x10, x10, L1001
L1001:
    .option push
    .option rvc
    c.or x14, x8
    .option pop
L1002:
    andi x3, x5, -216
L1003:
    sh x5, 1624(x9)
L1004:
    .option push
    .option rvc
    c.beqz x10, L1006
    .option pop
L1005:
    lhu x20, 1832(x9)
L1006:
    blt x12, x14, L1008
L1007:
    bltu x3, x10, L1010
L1008:
    lw x24, 944(x8)
L1009:
    slli x22, x3, 3
L1010:
    .option push
    .option rvc
    c.srai x15, 22
    .option pop
L1011:
    div x16, x22, x21
L1012:
    bgeu x15, x16, L1016
L1013:
    .option push
    .option rvc
    c.srai x15, 18
    .option pop
L1014:
    sltiu x6, x21, -1946
L1015:
    call leaf0
L1016:
    lh x21, 442(x9)
L1017:
    sltu x26, x6, x30
L1018:
    and x31, x21, x26
L1019:
    .option push
    .option rvc
    c.beqz x10, L1020
    .option pop
L1020:
    lw x19, 1660(x8)
L1021:
    rem x19, x31, x31
L1022:
    bge x19, x31, L1024
L1023:
    sub x27, x31, x12
L1024:
    beq x27, x27, L1027
L1025:
    sra x30, x27, x19
L1026:
    sh x27, 1674(x8)
L1027:
    .option push
    .option rvc
    c.srai x11, 26
    .option pop
L1028:
    slt x11, x30, x27
L1029:
    add x11, x22, x11
L1030:
    .option push
    .option rvc
    c.xor x14, x8
    .option pop
L1031:
    andi x24, x11, -612
L1032:
    div x21, x11, x3
L1033:
    .option push
    .option rvc
    c.srai x13, 19
    .option pop
L1034:
    lw x17, 776(x9)
L1035:
    sll x29, x17, x13
L1036:
    la x6, L1037
    jr x6
L1037:
    .option push
    .option rvc
    c.andi x13, 6
    .option pop
L1038:
    mulhu x26, x28, x6
L1039:
    lh x18, 1346(x9)
L1040:
    sb x13, 457(x9)
L1041:
    lw x18, 208(x9)
L1042:
    la x29, L1044
    jr x29
L1043:
    srli x17, x18, 22
L1044:
    .option push
    .option rvc
    c.sw x11, 0(x8)
    .option pop
L1045:
    .option push
    .option rvc
    c.slli x13, 3
    .option pop
L1046:
    addi x14, x17, -574
L1047:
    lw x7, 856(x8)
L1048:
    bltu x14, x11, L1050
L1049:
    addi x26, x24, -485
L1050:
    sh x14, 226(x8)
L1051:
    .option push
    .option rvc
    c.j L1053
    .option pop
L1052:
    div x13, x7, x7
L1053:
    .option push
    .option rvc
    c.j L1056
    .option pop
L1054:
    call leaf1
L1055:
    .option push
    .option rvc
    c.li x27, -25
    .option pop
L1056:
    lbu x14, 1762(x9)
L1057:
    div x24, x13, x26
L1058:
    mulh x26, x18, x27
L1059:
    lhu x23, 1360(x8)
L1060:
    lw x13, 1512(x9)
L1061:
    beq x12, x23, L1062
L1062:
    .option push
    .option rvc
    c.beqz x11, L1063
    .option pop
L1063:
    lui x13, 0x5e65
L1064:
    lw x21, 1108(x9)
L1065:
    la x26, L1066
    jr x26
L1066:
    and x19, x13, x14
L1067:
    .option push
    .option rvc
    c.xor x15, x9
    .option pop
L1068:
    lw x15, 1384(x9)
L1069:
    srl x19, x15, x19
L1070:
    lui x18, 0xe8140
L1071:
    mul x21, x15, x5
L1072:
    .option push
    .option rvc
    c.mv x31, x30
    .option pop
L1073:
    .option push
    .option rvc
    c.add x15, x6
    .option pop
L1074:
    sll x14, x16, x25
L1075:
    .option push
    .option rvc
    c.srai x15, 17
    .option pop
L1076:
    lui x15, 0x6741
L1077:
    lb x19, 1624(x9)
L1078:
    slt x10, x15, x15
L1079:
    .option push
    .option rvc
    c.bnez x12, L1083
    .option pop
L1080:
    srai x4, x10, 24
L1081:
    addi x4, x19, 1536
L1082:
    xor x5, x4, x6
L1083:
    beq x4, x10, L1087
L1084:
    remu x29, x4, x24
L1085:
    .option push
    .option rvc
    c.slli x19, 8
    .option pop
L1086:
    xori x19, x29, -1936
L1087:
    call leaf1
L1088:
    slti x10, x19, -1309
L1089:
    .option push
    .option rvc
    c.add x13, x29
    .option pop
L1090:
    .option push
    .option rvc
    c.srai x11, 5
    .option pop
L1091:
    call leaf2
L1092:
    mul x4, x28, x10
L1093:
    addi x30, x4, -1772
L1094:
    sh x16, 1906(x9)
L1095:
    .option push
    .option rvc
    c.add x20, x29
    .option pop
L1096:
    .option push
    .option rvc
    c.bnez x10, L1099
    .option pop
L1097:
    addi x26, x20, 985
L1098:
    lw x13, 112(x9)
L1099:
    .option push
    .option rvc
    c.and x13, x13
    .option pop
L1100:
    xori x18, x13, -720
L1101:
    .option push
    .option rvc
    c.add x25, x19
    .option pop
L1102:
    slli x25, x13, 8
L1103:
    sltiu x12, x30, -1280
L1104:
    xor x5, x25, x30
L1105:
    mul x31, x12, x7
L1106:
    .option push
    .option rvc
    c.sw x10, 96(x9)
    .option pop
L1107:
    ori x11, x31, -476
L1108:
    mulhu x19, x5, x5
L1109:
    lw x4, 1936(x8)
L1110:
    mulh x26, x19, x11
L1111:
    and x6, x4, x4
L1112:
    rem x16, x26, x4
L1113:
    .option push
    .option rvc
    c.j L1116
    .option pop
L1114:
    blt x6, x6, L1117
L1115:
    .option push
    .option rvc
    c.sub x14, x15
    .option pop
L1116:
    ori x13, x27, 430
L1117:
    lbu x19, 906(x9)
L1118:
    .option push
    .option rvc
    c.sw x12, 28(x8)
    .option pop
L1119:
    lh x19, 230(x8)
L1120:
    .option push
    .option rvc
    c.slli x31, 25
    .option pop
L1121:
    sb x22, 1767(x8)
L1122:
    sub x23, x19, x5
L1123:
    mulh x28, x19, x23
L1124:
    srai x26, x28, 9
L1125:
    bgeu x26, x26, L1126
L1126:
    ori x4, x23, 129
L1127:
    la x10, L1128
    jr x10
L1128:
    srai x23, x26, 19
L1129:
    xor x7, x6, x23
L1130:
    bge x23, x27, L1132
L1131:
    lbu x10, 1169(x8)
L1132:
    sltiu x20, x14, -654
L1133:
    .option push
    .option rvc
    c.sw x15, 92(x9)
    .option pop
L1134:
    bge x0, x7, L1138
L1135:
    xori x24, x11, -1740
L1136:
    .option push
    .option rvc
    c.j L1139
    .option pop
L1137:
    la x29, L1138
    jr x29
L1138:
    beq x18, x28, L1142
L1139:
    jal x0, L1141
L1140:
    call leaf2
L1141:
    mulh x10, x29, x24
L1142:
    .option push
    .option rvc
    c.andi x11, 28
    .option pop
L1143:
    ori x24, x26, -545
L1144:
    mul x13, x11, x4
L1145:
    beq x13, x24, L1147
L1146:
    sb x13, 678(x9)
L1147:
    .option push
    .option rvc
    c.or x14, x15
    .option pop
L1148:
    mul x12, x13, x14
L1149:
    .option push
    .option rvc
    c.and x15, x9
    .option pop
L1150:
    call leaf0
L1151:
    bne x5, x14, L1152
L1152:
    lw x15, 636(x8)
L1153:
    slli x15, x15, 19
L1154:
    .option push
    .option rvc
    c.add x15, x23
    .option pop
L1155:
    xori x18, x15, -1297
L1156:
    .option push
    .option rvc
    c.sw x13, 84(x9)
    .option pop
L1157:
    .option push
    .option rvc
    c.sub x11, x15
    .option pop
L1158:
    slti x17, x11, 1944
L1159:
    mulhsu x17, x5, x18
L1160:
    ori x21, x17, 1175
L1161:
    .option push
    .option rvc
    c.and x13, x8
    .option pop
L1162:
    lb x16, 1583(x9)
L1163:
    bgeu x21, x13, L1164
L1164:
    bge x13, x21, L1166
L1165:
    andi x12, x13, 1737
L1166:
    call leaf0
L1167:
    .option push
    .option rvc
    c.addi x14, 29
    .option pop
L1168:
    .option push
    .option rvc
    c.mv x25, x21
    .option pop
L1169:
    ori x3, x7, -1894
L1170:
    la x24, L1172
    jr x24
L1171:
    .option push
    .option rvc
    c.and x14, x12
    .option pop
L1172:
    mul x3, x24, x29
L1173:
    remu x21, x31, x11
L1174:
    .option push
    .option rvc
    c.srli x13, 4
    .option pop
L1175:
    xori x15, x13, 355
L1176:
    .option push
    .option rvc
    c.srli x15, 13
    .option pop
L1177:
    lhu x10, 1748(x9)
L1178:
    .option push
    .option rvc
    c.addi x31, 19
    .option pop
L1179:
    .option push
    .option rvc
    c.li x4, 2
    .option pop
L1180:
    srli x12, x10, 0
L1181:
    sltu x6, x12, x27
L1182:
    .option push
    .option rvc
    c.and x11, x12
    .option pop
L1183:
    bne x6, x12, L1184
L1184:
    andi x10, x6, 910
L1185:
    sh x6, 152(x8)
L1186:
    slt x20, x13, x22
L1187:
    jal x0, L1188
L1188:
    srai x23, x11, 16
L1189:
    slti x23, x20, 1456
L1190:
    slti x23, x18, 1117
L1191:
    slt x30, x28, x23
L1192:
    xor x28, x30, x6
L1193:
    .option push
    .option rvc
    c.andi x12, 12
    .option pop
L1194:
    .option push
    .option rvc
    c.li x28, 3
    .option pop
L1195:
    .option push
    .option rvc
    c.sub x14, x11
    .option pop
L1196:
    andi x15, x28, -62
L1197:
    addi x24, x14, 668
L1198:
    call leaf1
L1199:
    bgeu x29, x24, L1201
L1200:
    bgeu x14, x11, L1202
L1201:
    slt x29, x24, x7
L1202:
    .option push
    .option rvc
    c.sw x11, 80(x9)
    .option pop
L1203:
    .option push
    .option rvc
    c.lw x11, 72(x9)
    .option pop
L1204:
    addi x11, x11, 1526
L1205:
    bge x11, x16, L1209
L1206:
    mulh x7, x16, x29
L1207:
    call leaf3
L1208:
    sh x3, 1254(x9)
L1209:
    addi x19, x7, 977
L1210:
    xor x16, x19, x11
L1211:
    .option push
    .option rvc
    c.sw x12, 24(x8)
    .option pop
L1212:
    srli x16, x26, 31
L1213:
    .option push
    .option rvc
    c.addi x23, 26
    .option pop
L1214:
    .option push
    .option rvc
    c.j L1216
    .option pop
L1215:
    call leaf0
L1216:
    sltiu x17, x0, -685
L1217:
    addi x13, x24, -944
L1218:
    add x13, x13, x17
L1219:
    slt x12, x17, x3
L1220:
    lbu x3, 1285(x9)
L1221:
    slli x30, x12, 3
L1222:
    lw x6, 1916(x9)
L1223:
    .option push
    .option rvc
    c.addi x24, -1
    .option pop
L1224:
    slti x24, x24, 1757
L1225:
    call leaf3
L1226:
    mulhsu x14, x28, x6
L1227:
    .option push
    .option rvc
    c.j L1229
    .option pop
L1228:
    or x27, x24, x24
L1229:
    xori x27, x24, 913
L1230:
    andi x6, x27, -1334
L1231:
    .option push
    .option rvc
    c.xor x13, x14
    .option pop
L1232:
    .option push
    .option rvc
    c.li x30, 9
    .option pop
L1233:
    mulh x30, x13, x30
L1234:
    .option push
    .option rvc
    c.sub x10, x15
    .option pop
L1235:
    sb x21, 1532(x8)
L1236:
    srl x20, x30, x11
L1237:
    beq x30, x30, L1241
L1238:
    srai x7, x13, 13
L1239:
    .option push
    .option rvc
    c.andi x15, -19
    .option pop
L1240:
    lw x26, 1916(x9)
L1241:
    sb x15, 1474(x9)
L1242:
    .option push
    .option rvc
    c.and x14, x14
    .option pop
L1243:
    call leaf0
L1244:
    lh x14, 414(x9)
L1245:
    remu x12, x22, x22
L1246:
    and x27, x14, x0
L1247:
    or x30, x26, x27
L1248:
    rem x12, x25, x12
L1249:
    .option push
    .option rvc
    c.slli x21, 17
    .option pop
L1250:
    remu x7, x21, x23
L1251:
    .option push
    .option rvc
    c.addi x6, 16
    .option pop
L1252:
    srai x28, x24, 31
L1253:
    xor x25, x6, x28
L1254:
    .option push
    .option rvc
    c.or x11, x13
    .option pop
L1255:
    slti x7, x11, 816
L1256:
    sub x7, x7, x25
L1257:
    call leaf3
L1258:
    andi x15, x19, 671
L1259:
    mul x3, x5, x15
L1260:
    slli x17, x25, 11
L1261:
    call leaf0
L1262:
    la x5, L1263
    jr x5
L1263:
    sll x31, x13, x3
L1264:
    .option push
    .option rvc
    c.srai x11, 4
    .option pop
L1265:
    .option push
    .option rvc
    c.add x20, x15
    .option pop
L1266:
    .option push
    .option rvc
    c.andi x12, -32
    .option pop
L1267:
    sw x11, 112(x9)
L1268:
    sb x4, 1450(x9)
L1269:
    lh x25, 1316(x8)
L1270:
    and x24, x20, x25
L1271:
    .option push
    .option rvc
    c.slli x28, 25
    .option pop
L1272:
    andi x28, x29, 1149
L1273:
    lb x29, 1424(x8)
L1274:
    sra x17, x13, x13
L1275:
    .option push
    .option rvc
    c.sub x14, x13
    .option pop
L1276:
    .option push
    .option rvc
    c.andi x14, 17
    .option pop
L1277:
    divu x4, x17, x14
L1278:
    lw x13, 1368(x9)
L1279:
    srai x13, x13, 16
L1280:
    beq x13, x15, L1281
L1281:
    srl x15, x29, x4
L1282:
    beq x20, x15, L1283
L1283:
    addi x23, x0, 338
L1284:
    sltu x3, x13, x13
L1285:
    or x17, x22, x0
L1286:
    beq x3, x23, L1290
L1287:
    add x14, x17, x17
L1288:
    lh x7, 564(x8)
L1289:
    ori x3, x14, 1557
L1290:
    .option push
    .option rvc
    c.or x15, x14
    .option pop
L1291:
    .option push
    .option rvc
    c.or x12, x10
    .option pop
L1292:
    sll x29, x3, x15
L1293:
    .option push
    .option rvc
    c.xor x13, x12
    .option pop
L1294:
    ori x13, x25, -1874
L1295:
    lhu x22, 734(x8)
L1296:
    lhu x5, 1508(x8)
L1297:
    .option push
    .option rvc
    c.addi x25, -9
    .option pop
L1298:
    .option push
    .option rvc
    c.mv x24, x23
    .option pop
L1299:
    slt x23, x22, x25
L1300:
    remu x20, x23, x10
L1301:
    .option push
    .option rvc
    c.j L1304
    .option pop
L1302:
    .option push
    .option rvc
    c.and x13, x9
    .option pop
L1303:
    sub x20, x13, x24
L1304:
    call leaf3
L1305:
    sll x29, x20, x13
L1306:
    sh x13, 834(x8)
L1307:
    divu x7, x20, x13
L1308:
    divu x21, x16, x23
L1309:
    .option push
    .option rvc
    c.and x11, x11
    .option pop
L1310:
    divu x22, x7, x31
L1311:
    sll x30, x3, x22
L1312:
    remu x30, x19, x11
L1313:
    sh x19, 454(x8)
L1314:
    slt x3, x30, x29
L1315:
    lb x26, 65(x8)
L1316:
    .option push
    .option rvc
    c.add x26, x31
    .option pop
L1317:
    div x15, x27, x26
L1318:
    beq x15, x26, L1319
L1319:
    sltu x15, x20, x26
L1320:
    lhu x24, 362(x9)
L1321:
    xor x22, x17, x24
L1322:
    la x15, L1325
    jr x15
L1323:
    and x6, x24, x15
L1324:
    lhu x25, 830(x8)
L1325:
    ori x12, x6, -95
L1326:
    .option push
    .option rvc
    c.sw x14, 64(x8)
    .option pop
L1327:
    bgeu x6, x0, L1331
L1328:
    .option push
    .option rvc
    c.beqz x14, L1329
    .option pop
L1329:
    slt x24, x12, x25
L1330:
    and x28, x26, x25
L1331:
    slt x27, x28, x12
L1332:
    add x24, x27, x28
L1333:
    .option push
    .option rvc
    c.and x11, x13
    .option pop
L1334:
    sll x19, x11, x11
L1335:
    srl x24, x11, x20
L1336:
    sub x16, x0, x17
L1337:
    .option push
    .option rvc
    c.beqz x14, L1341
    .option pop
L1338:
    srl x31, x24, x16
L1339:
    .option push
    .option rvc
    c.slli x24, 23
    .option pop
L1340:
    mulhu x30, x7, x24
L1341:
    add x3, x30, x3
L1342:
    or x29, x24, x3
L1343:
    blt x29, x29, L1346
L1344:
    sw x15, 1444(x9)
L1345:
    .option push
    .option rvc
    c.or x10, x15
    .option pop
L1346:
    .option push
    .option rvc
    c.add x3, x25
    .option pop
L1347:
    blt x10, x3, L1350
L1348:
    sw x10, 1828(x9)
L1349:
    call leaf0
L1350:
    .option push
    .option rvc
    c.andi x11, 25
    .option pop
L1351:
    add x11, x14, x3
L1352:
    sw x20, 656(x8)
L1353:
    jal x0, L1356
L1354:
    bgeu x3, x28, L1356
L1355:
    sll x3, x3, x11
L1356:
    srl x31, x31, x11
L1357:
    .option push
    .option rvc
    c.xor x13, x8
    .option pop
L1358:
    xori x12, x6, 1430
L1359:
    lui x24, 0xbd68a
L1360:
    xori x5, x24, -1463
L1361:
    add x30, x5, x5
L1362:
    call leaf1
L1363:
    call leaf1
L1364:
    bgeu x26, x5, L1366
L1365:
    lbu x28, 414(x8)
L1366:
    sub x18, x19, x5
L1367:
    andi x18, x28, 1201
L1368:
    .option push
    .option rvc
    c.and x13, x15
    .option pop
L1369:
    jal x0, L1370
L1370:
    beq x3, x18, L1372
L1371:
    blt x18, x13, L1373
L1372:
    blt x12, x18, L1374
L1373:
    call leaf3
L1374:
    .option push
    .option rvc
    c.srli x14, 18
    .option pop
L1375:
    .option push
    .option rvc
    c.add x22, x25
    .option pop
L1376:
    .option push
    .option rvc
    c.beqz x13, L1379
    .option pop
L1377:
    la x4, L1379
    jr x4
L1378:
    slli x23, x16, 2
L1379:
    remu x15, x14, x4
L1380:
    and x15, x4, x15
L1381:
    bne x15, x15, L1383
L1382:
    srli x3, x15, 29
L1383:
    .option push
    .option rvc
    c.xor x14, x8
    .option pop
L1384:
    srl x16, x14, x30
L1385:
    lb x16, 2013(x8)
L1386:
    remu x12, x14, x14
L1387:
    divu x23, x16, x12
L1388:
    xor x23, x12, x13
L1389:
    sll x10, x12, x23
L1390:
    la x16, L1393
    jr x16
L1391:
    slti x17, x23, 968
L1392:
    .option push
    .option rvc
    c.bnez x12, L1395
    .option pop
L1393:
    xori x3, x10, 674
L1394:
    ori x7, x3, 1080
L1395:
    .option push
    .option rvc
    c.xor x11, x11
    .option pop
L1396:
    .option push
    .option rvc
    c.andi x11, -15
    .option pop
L1397:
    sll x21, x26, x23
L1398:
    bne x11, x19, L1399
L1399:
    sltu x6, x30, x22
L1400:
    slli x24, x22, 11
L1401:
    lw x11, 44(x8)
L1402:
    andi x11, x4, 480
L1403:
    or x21, x24, x11
L1404:
    .option push
    .option rvc
    c.xor x11, x10
    .option pop
L1405:
    .option push
    .option rvc
    c.slli x29, 23
    .option pop
L1406:
    .option push
    .option rvc
    c.and x15, x9
    .option pop
L1407:
    beq x15, x29, L1411
L1408:
    .option push
    .option rvc
    c.andi x14, -9
    .option pop
L1409:
    ori x31, x10, -1724
L1410:
    xor x21, x14, x14
L1411:
    blt x14, x21, L1414
L1412:
    sb x30, 339(x8)
L1413:
    bgeu x14, x5, L1416
L1414:
    call leaf3
L1415:
    divu x27, x14, x21
L1416:
    .option push
    .option rvc
    c.j L1418
    .option pop
L1417:
    lhu x11, 1300(x8)
L1418:
    .option push
    .option rvc
    c.lw x13, 8(x8)
    .option pop
L1419:
    sll x13, x3, x13
L1420:
    .option push
    .option rvc
    c.j L1423
    .option pop
L1421:
    .option push
    .option rvc
    c.sw x10, 24(x8)
    .option pop
L1422:
    lh x13, 1116(x8)
L1423:
    rem x25, x0, x13
L1424:
    .option push
    .option rvc
    c.srai x13, 25
    .option pop
L1425:
    .option push
    .option rvc
    c.sw x10, 64(x9)
    .option pop
L1426:
    .option push
    .option rvc
    c.li x26, 25
    .option pop
L1427:
    .option push
    .option rvc
    c.or x11, x15
    .option pop
L1428:
    ori x12, x13, 1085
L1429:
    .option push
    .option rvc
    c.andi x14, 5
    .option pop
L1430:
    lui x12, 0x6b37
L1431:
    slli x6, x12, 23
L1432:
    xori x20, x6, -564
L1433:
    addi x15, x20, -1636
L1434:
    andi x16, x15, -1723
L1435:
    divu x16, x16, x15
L1436:
    bltu x12, x22, L1437
L1437:
    lhu x22, 1668(x9)
L1438:
    sltu x22, x22, x16
L1439:
    or x12, x0, x22
L1440:
    slti x28, x24, 1423
L1441:
    .option push
    .option rvc
    c.sw x15, 32(x9)
    .option pop
L1442:
    and x28, x26, x22
L1443:
    srli x20, x28, 20
L1444:
    slt x11, x28, x20
L1445:
    lbu x4, 1278(x8)
L1446:
    sub x24, x18, x0
L1447:
    add x13, x11, x26
L1448:
    lbu x3, 762(x8)
L1449:
    bltu x14, x3, L1453
L1450:
    la x6, L1452
    jr x6
L1451:
    .option push
    .option rvc
    c.add x10, x26
    .option pop
L1452:
    sh x3, 1182(x9)
L1453:
    blt x3, x10, L1455
L1454:
    .option push
    .option rvc
    c.andi x12, 25
    .option pop
L1455:
    sb x11, 1915(x8)
L1456:
    la x5, L1459
    jr x5
L1457:
    slli x5, x5, 4
L1458:
    bne x21, x5, L1460
L1459:
    jal x0, L1462
L1460:
    la x17, L1463
    jr x17
L1461:
    add x15, x5, x5
L1462:
    .option push
    .option rvc
    c.beqz x11, L1464
    .option pop
L1463:
    beq x15, x20, L1466
L1464:
    srl x15, x17, x5
L1465:
    .option push
    .option rvc
    c.or x15, x15
    .option pop
L1466:
    call leaf1
L1467:
    add x4, x15, x15
L1468:
    andi x30, x21, -1837
L1469:
    add x19, x29, x30
L1470:
    and x30, x4, x30
L1471:
    .option push
    .option rvc
    c.j L1474
    .option pop
L1472:
    .option push
    .option rvc
    c.or x12, x13
    .option pop
L1473:
    slti x17, x3, 1232
L1474:
    lhu x25, 1474(x8)
L1475:
    call leaf0
L1476:
    .option push
    .option rvc
    c.beqz x13, L1479
    .option pop
L1477:
    .option push
    .option rvc
    c.beqz x11, L1478
    .option pop
L1478:
    call leaf3
L1479:
    call leaf1
L1480:
    call leaf1
L1481:
    .option push
    .option rvc
    c.sw x14, 60(x9)
    .option pop
L1482:
    add x4, x25, x29
L1483:
    ori x4, x4, 1484
L1484:
    add x22, x25, x4
L1485:
    bltu x22, x4, L1487
L1486:
    remu x30, x4, x22
L1487:
    or x30, x30, x4
L1488:
    sltiu x21, x12, -985
L1489:
    .option push
    .option rvc
    c.andi x13, 10
    .option pop
L1490:
    blt x13, x21, L1492
L1491:
    ori x21, x7, 208
L1492:
    lb x25, 1295(x8)
L1493:
    sb x16, 644(x9)
L1494:
    srai x16, x21, 18
L1495:
    la x26, L1496
    jr x26
L1496:
    lh x5, 1176(x8)
L1497:
    beq x26, x16, L1499
L1498:
    add x29, x22, x26
L1499:
    rem x14, x26, x6
L1500:
    srli x16, x14, 12
L1501:
    sh x16, 286(x8)
L1502:
    sltu x20, x11, x14
L1503:
    .option push
    .option rvc
    c.bnez x15, L1507
    .option pop
L1504:
    xor x19, x5, x20
L1505:
    sltu x29, x19, x20
L1506:
    blt x19, x19, L1507
L1507:
    addi x29, x20, -313
L1508:
    lbu x6, 1902(x9)
L1509:
    .option push
    .option rvc
    c.andi x10, 24
    .option pop
L1510:
    la x15, L1513
    jr x15
L1511:
    srl x16, x6, x20
L1512:
    .option push
    .option rvc
    c.xor x14, x8
    .option pop
L1513:
    .option push
    .option rvc
    c.j L1515
    .option pop
L1514:
    andi x29, x25, 1212
L1515:
    .option push
    .option rvc
    c.mv x18, x5
    .option pop
L1516:
    lb x18, 1617(x8)
L1517:
    sb x18, 101(x8)
L1518:
    .option push
    .option rvc
    c.mv x3, x12
    .option pop
L1519:
    la x20, L1520
    jr x20
L1520:
    call leaf1
L1521:
    sb x20, 95(x9)
L1522:
    .option push
    .option rvc
    c.xor x13, x9
    .option pop
L1523:
    .option push
    .option rvc
    c.addi x11, 13
    .option pop
L1524:
    .option push
    .option rvc
    c.beqz x12, L1526
    .option pop
L1525:
    bgeu x26, x13, L1529
L1526:
    srli x5, x10, 22
L1527:
    mulhsu x3, x11, x5
L1528:
    .option push
    .option rvc
    c.mv x24, x29
    .option pop
L1529:
    call leaf2
L1530:
    sltiu x26, x0, 1976
L1531:
    or x22, x11, x26
L1532:
    sh x12, 708(x9)
L1533:
    lb x22, 1296(x8)
L1534:
    rem x22, x15, x14
L1535:
    srl x30, x22, x22
L1536:
    bltu x12, x30, L1539
L1537:
    mulhu x22, x22, x22
L1538:
    la x26, L1541
    jr x26
L1539:
    mulhu x29, x0, x19
L1540:
    .option push
    .option rvc
    c.addi x10, -12
    .option pop
L1541:
    slli x27, x29, 5
L1542:
    .option push
    .option rvc
    c.andi x12, 12
    .option pop
L1543:
    and x14, x10, x12
L1544:
    .option push
    .option rvc
    c.bnez x14, L1548
    .option pop
L1545:
    .option push
    .option rvc
    c.xor x13, x9
    .option pop
L1546:
    .option push
    .option rvc
    c.j L1549
    .option pop
L1547:
    lhu x18, 668(x9)
L1548:
    sll x28, x14, x14
L1549:
    lw x28, 276(x9)
L1550:
    bgeu x28, x15, L1552
L1551:
    .option push
    .option rvc
    c.xor x10, x15
    .option pop
L1552:
    lui x10, 0x1bd1a
L1553:
    call leaf0
L1554:
    sltiu x19, x10, -126
L1555:
    .option push
    .option rvc
    c.xor x12, x8
    .option pop
L1556:
    slti x12, x19, 799
L1557:
    lhu x23, 1190(x9)
L1558:
    srl x21, x27, x12
L1559:
    .option push
    .option rvc
    c.xor x11, x11
    .option pop
L1560:
    slti x29, x21, -192
L1561:
    lbu x17, 466(x8)
L1562:
    blt x17, x28, L1566
L1563:
    call leaf1
L1564:
    andi x23, x28, 99
L1565:
    .option push
    .option rvc
    c.mv x17, x25
    .option pop
L1566:
    .option push
    .option rvc
    c.li x7, -19
    .option pop
L1567:
    sll x27, x4, x23
L1568:
    bltu x7, x29, L1570
L1569:
    .option push
    .option rvc
    c.addi x19, -18
    .option pop
L1570:
    sub x20, x7, x15
L1571:
    xor x31, x20, x27
L1572:
    bge x6, x19, L1574
L1573:
    add x22, x20, x20
L1574:
    mulh x4, x31, x31
L1575:
    bne x22, x31, L1576
L1576:
    .option push
    .option rvc
    c.andi x13, -25
    .option pop
L1577:
    sw x13, 784(x8)
L1578:
    srl x17, x22, x23
L1579:
    remu x12, x17, x4
L1580:
    and x23, x23, x20
L1581:
    rem x31, x16, x28
L1582:
    sltu x31, x31, x31
L1583:
    ori x26, x31, 1528
L1584:
    lui x17, 0x27fdf
L1585:
    .option push
    .option rvc
    c.xor x13, x9
    .option pop
L1586:
    lw x22, 1876(x9)
L1587:
    lw x25, 824(x8)
L1588:
    .option push
    .option rvc
    c.and x13, x10
    .option pop
L1589:
    .option push
    .option rvc
    c.srai x13, 14
    .option pop
L1590:
    mulhsu x5, x23, x13
L1591:
    call leaf1
L1592:
    .option push
    .option rvc
    c.j L1593
    .option pop
L1593:
    sll x6, x13, x21
L1594:
    slli x6, x14, 15
L1595:
    addi x6, x6, 692
L1596:
    .option push
    .option rvc
    c.sw x14, 80(x9)
    .option pop
L1597:
    xori x10, x14, 1301
L1598:
    blt x10, x19, L1600
L1599:
    jal x0, L1601
L1600:
    .option push
    .option rvc
    c.sw x13, 84(x8)
    .option pop
L1601:
    sltiu x5, x3, 2012
L1602:
    ori x30, x19, -1306
L1603:
    slt x20, x16, x10
L1604:
    .option push
    .option rvc
    c.bnez x13, L1608
    .option pop
L1605:
    lw x24, 436(x8)
L1606:
    sra x28, x17, x18
L1607:
    .option push
    .option rvc
    c.addi x10, 10
    .option pop
L1608:
    .option push
    .option rvc
    c.beqz x10, L1612
    .option pop
L1609:
    addi x27, x15, -964
L1610:
    ori x13, x27, -836
L1611:
    .option push
    .option rvc
    c.j L1613
    .option pop
L1612:
    mulhu x7, x10, x13
L1613:
    lh x12, 1066(x9)
L1614:
    xori x12, x13, 653
L1615:
    .option push
    .option rvc
    c.srli x12, 31
    .option pop
L1616:
    xor x24, x4, x12
L1617:
    .option push
    .option rvc
    c.srai x12, 25
    .option pop
L1618:
    addi x11, x25, -1659
L1619:
    lb x11, 1850(x9)
L1620:
    .option push
    .option rvc
    c.li x3, -20
    .option pop
L1621:
    sub x12, x11, x3
L1622:
    blt x12, x12, L1623
L1623:
    lbu x24, 1353(x8)
L1624:
    call leaf1
L1625:
    call leaf1
L1626:
    .option push
    .option rvc
    c.and x15, x12
    .option pop
L1627:
    .option push
    .option rvc
    c.and x10, x11
    .option pop
L1628:
    lw x10, 716(x9)
L1629:
    srl x7, x10, x0
L1630:
    addi x4, x15, 461
L1631:
    .option push
    .option rvc
    c.add x3, x14
    .option pop
L1632:
    .option push
    .option rvc
    c.addi x4, -9
    .option pop
L1633:
    bge x3, x4, L1636
L1634:
    xori x28, x6, -1751
L1635:
    lui x26, 0xadfb0
L1636:
    .option push
    .option rvc
    c.sw x15, 0(x8)
    .option pop
L1637:
    .option push
    .option rvc
    c.and x11, x10
    .option pop
L1638:
    div x18, x27, x11
L1639:
    .option push
    .option rvc
    c.and x14, x8
    .option pop
L1640:
    mulh x31, x14, x14
L1641:
    lbu x10, 1270(x9)
L1642:
    .option push
    .option rvc
    c.mv x22, x3
    .option pop
L1643:
    and x22, x10, x22
L1644:
    sw x22, 1064(x8)
L1645:
    sh x3, 778(x8)
L1646:
    .option push
    .option rvc
    c.j L1649
    .option pop
L1647:
    sltiu x3, x22, -703
L1648:
    .option push
    .option rvc
    c.srai x11, 28
    .option pop
L1649:
    .option push
    .option rvc
    c.sw x10, 8(x8)
    .option pop
L1650:
    lh x11, 624(x8)
L1651:
    addi x10, x3, 1503
L1652:
    lbu x10, 775(x8)
L1653:
    and x24, x11, x17
L1654:
    .option push
    .option rvc
    c.sub x13, x14
    .option pop
L1655:
    div x18, x24, x13
L1656:
    .option push
    .option rvc
    c.sub x11, x10
    .option pop
L1657:
    la x12, L1659
    jr x12
L1658:
    sra x13, x11, x18
L1659:
    .option push
    .option rvc
    c.lw x15, 108(x9)
    .option pop
L1660:
    beq x25, x13, L1661
L1661:
    andi x5, x12, 1103
L1662:
    divu x5, x5, x13
L1663:
    xor x22, x5, x5
L1664:
    .option push
    .option rvc
    c.lw x12, 12(x8)
    .option pop
L1665:
    xor x11, x22, x17
L1666:
    lhu x23, 178(x9)
L1667:
    slt x23, x12, x19
L1668:
    sb x23, 476(x8)
L1669:
    sll x23, x23, x23
L1670:
    jal x0, L1671
L1671:
    .option push
    .option rvc
    c.slli x23, 12
    .option pop
L1672:
    andi x31, x23, -788
L1673:
    jal x0, L1674
L1674:
    remu x31, x10, x23
L1675:
    .option push
    .option rvc
    c.sub x13, x15
    .option pop
L1676:
    .option push
    .option rvc
    c.and x12, x10
    .option pop
L1677:
    .option push
    .option rvc
    c.mv x12, x10
    .option pop
L1678:
    sltiu x16, x26, -146
L1679:
    sltu x21, x16, x12
L1680:
    .option push
    .option rvc
    c.xor x12, x9
    .option pop
L1681:
    bgeu x4, x16, L1682
L1682:
    sw x28, 452(x8)
L1683:
    blt x16, x16, L1687
L1684:
    add x26, x21, x12
L1685:
    addi x20, x21, -1557
L1686:
    xor x24, x20, x22
L1687:
    .option push
    .option rvc
    c.sub x14, x14
    .option pop
L1688:
    sub x23, x14, x7
L1689:
    ori x31, x23, 135
L1690:
    .option push
    .option rvc
    c.mv x3, x18
    .option pop
L1691:
    .option push
    .option rvc
    c.slli x23, 29
    .option pop
L1692:
    bgeu x10, x23, L1693
L1693:
    sll x26, x31, x21
L1694:
    bne x13, x11, L1695
L1695:
    call leaf1
L1696:
    .option push
    .option rvc
    c.add x26, x21
    .option pop
L1697:
    .option push
    .option rvc
    c.or x13, x9
    .option pop
L1698:
    lh x6, 1930(x9)
L1699:
    lbu x6, 711(x9)
L1700:
    or x18, x6, x13
L1701:
    .option push
    .option rvc
    c.mv x16, x16
    .option pop
L1702:
    srl x24, x20, x16
L1703:
    .option push
    .option rvc
    c.slli x22, 14
    .option pop
L1704:
    sh x22, 1706(x9)
L1705:
    sltiu x26, x14, 583
L1706:
    xor x21, x26, x26
L1707:
    beq x21, x26, L1711
L1708:
    mulhsu x15, x13, x22
L1709:
    beq x26, x15, L1710
L1710:
    jal x0, L1712
L1711:
    jal x0, L1712
L1712:
    rem x15, x21, x22
L1713:
    sra x28, x25, x22
L1714:
    .option push
    .option rvc
    c.add x18, x5
    .option pop
L1715:
    .option push
    .option rvc
    c.beqz x14, L1717
    .option pop
L1716:
    add x11, x18, x16
L1717:
    sra x11, x22, x18
L1718:
    slti x10, x11, -540
L1719:
    .option push
    .option rvc
    c.andi x11, 9
    .option pop
L1720:
    srai x30, x26, 1
L1721:
    .option push
    .option rvc
    c.lw x10, 88(x8)
    .option pop
L1722:
    lhu x18, 1774(x8)
L1723:
    add x29, x18, x10
L1724:
    add x29, x10, x27
L1725:
    add x5, x18, x11
L1726:
    .option push
    .option rvc
    c.and x11, x9
    .option pop
L1727:
    slli x11, x17, 13
L1728:
    sltiu x15, x11, -1787
L1729:
    add x13, x11, x16
L1730:
    .option push
    .option rvc
    c.bnez x12, L1731
    .option pop
L1731:
    sra x13, x13, x24
L1732:
    .option push
    .option rvc
    c.srli x15, 24
    .option pop
L1733:
    .option push
    .option rvc
    c.and x10, x9
    .option pop
L1734:
    .option push
    .option rvc
    c.beqz x13, L1736
    .option pop
L1735:
    .option push
    .option rvc
    c.j L1736
    .option pop
L1736:
    lw x20, 1592(x8)
L1737:
    sll x20, x20, x20
L1738:
    ori x13, x20, 591
L1739:
    lb x27, 855(x9)
L1740:
    lbu x27, 629(x9)
L1741:
    call leaf0
L1742:
    sltiu x27, x27, 766
L1743:
    sw x27, 340(x8)
L1744:
    call leaf3
L1745:
    mul x15, x12, x27
L1746:
    lw x14, 1692(x8)
L1747:
    .option push
    .option rvc
    c.bnez x10, L1748
    .option pop
L1748:
    .option push
    .option rvc
    c.j L1750
    .option pop
L1749:
    la x20, L1752
    jr x20
L1750:
    .option push
    .option rvc
    c.add x4, x11
    .option pop
L1751:
    blt x20, x4, L1754
L1752:
    lhu x12, 1164(x8)
L1753:
    mulh x30, x12, x18
L1754:
    mulhu x3, x29, x4
L1755:
    .option push
    .option rvc
    c.sub x15, x8
    .option pop
L1756:
    lh x28, 926(x8)
L1757:
    .option push
    .option rvc
    c.or x15, x11
    .option pop
L1758:
    sh x14, 798(x9)
L1759:
    sub x7, x15, x15
L1760:
    lhu x31, 1486(x8)
L1761:
    lh x11, 1260(x9)
L1762:
    jal x0, L1765
L1763:
    bgeu x16, x11, L1765
L1764:
    srl x16, x31, x7
L1765:
    beq x11, x20, L1769
L1766:
    lh x3, 2022(x8)
L1767:
    div x28, x16, x11
L1768:
    .option push
    .option rvc
    c.bnez x10, L1770
    .option pop
L1769:
    addi x21, x16, 1476
L1770:
    bge x5, x28, L1771
L1771:
    bltu x3, x3, L1772
L1772:
    srl x10, x21, x3
L1773:
    divu x18, x10, x21
L1774:
    bge x27, x18, L1778
L1775:
    bgeu x10, x4, L1776
L1776:
    .option push
    .option rvc
    c.andi x13, -18
    .option pop
L1777:
    .option push
    .option rvc
    c.sw x13, 72(x9)
    .option pop
L1778:
    .option push
    .option rvc
    c.sub x15, x13
    .option pop
L1779:
    lh x29, 1144(x8)
L1780:
    sub x29, x15, x29
L1781:
    beq x29, x29, L1783
L1782:
    call leaf0
L1783:
    .option push
    .option rvc
    c.srai x14, 1
    .option pop
L1784:
    andi x16, x29, -864
L1785:
    sltiu x3, x16, -285
L1786:
    sub x4, x3, x3
L1787:
    lh x4, 92(x9)
L1788:
    sub x4, x14, x4
L1789:
    lhu x5, 1040(x9)
L1790:
    sb x4, 201(x8)
L1791:
    add x22, x5, x4
L1792:
    beq x4, x5, L1794
L1793:
    bge x12, x16, L1797
L1794:
    sltu x24, x7, x22
L1795:
    srl x28, x22, x23
L1796:
    and x5, x12, x0
L1797:
    .option push
    .option rvc
    c.beqz x12, L1798
    .option pop
L1798:
    and x12, x28, x24
L1799:
    xori x11, x28, 1840
L1800:
    mulhu x29, x0, x11
L1801:
    call leaf1
L1802:
    .option push
    .option rvc
    c.sw x15, 68(x9)
    .option pop
L1803:
    slti x18, x29, -1809
L1804:
    .option push
    .option rvc
    c.or x15, x8
    .option pop
L1805:
    lb x15, 391(x9)
L1806:
    .option push
    .option rvc
    c.srai x11, 17
    .option pop
L1807:
    rem x11, x14, x15
L1808:
    sra x21, x11, x12
L1809:
    slti x15, x21, 1739
L1810:
    la x30, L1812
    jr x30
L1811:
    bltu x6, x29, L1812
L1812:
    lbu x30, 111(x9)
L1813:
    lhu x15, 1174(x9)
L1814:
    blt x12, x30, L1815
L1815:
    .option push
    .option rvc
    c.sub x13, x15
    .option pop
L1816:
    sltiu x26, x17, 1299
L1817:
    sll x21, x19, x25
L1818:
    add x5, x26, x19
L1819:
    jal x0, L1820
L1820:
    .option push
    .option rvc
    c.sw x15, 16(x8)
    .option pop
L1821:
    .option push
    .option rvc
    c.andi x10, 17
    .option pop
L1822:
    and x10, x10, x12
L1823:
    lui x10, 0xc6ea8
L1824:
    lb x31, 1867(x9)
L1825:
    bne x3, x10, L1828
L1826:
    and x12, x18, x31
L1827:
    addi x24, x12, 551
L1828:
    jal x0, L1831
L1829:
    .option push
    .option rvc
    c.srli x10, 23
    .option pop
L1830:
    lw x4, 160(x9)
L1831:
    lh x18, 1772(x9)
L1832:
    .option push
    .option rvc
    c.srli x12, 12
    .option pop
L1833:
    lbu x12, 1049(x9)
L1834:
    call leaf1
L1835:
    la x18, L1836
    jr x18
L1836:
    xori x14, x17, 1368
L1837:
    lw x11, 656(x9)
L1838:
    lbu x30, 941(x9)
L1839:
    and x12, x28, x23
L1840:
    bge x31, x7, L1844
L1841:
    mulhu x12, x30, x4
L1842:
    and x12, x30, x30
L1843:
    slli x25, x4, 0
L1844:
    sw x31, 328(x9)
L1845:
    .option push
    .option rvc
    c.or x13, x10
    .option pop
L1846:
    and x7, x3, x12
L1847:
    sra x5, x7, x7
L1848:
    sub x5, x23, x22
L1849:
    .option push
    .option rvc
    c.or x14, x9
    .option pop
L1850:
    lui x31, 0x21ff7
L1851:
    xor x11, x31, x31
L1852:
    sb x14, 320(x8)
L1853:
    addi x22, x16, 720
L1854:
    .option push
    .option rvc
    c.andi x13, -3
    .option pop
L1855:
    bne x11, x13, L1856
L1856:
    .option push
    .option rvc
    c.xor x15, x9
    .option pop
L1857:
    srl x23, x22, x19
L1858:
    srl x14, x27, x23
L1859:
    mul x5, x23, x23
L1860:
    .option push
    .option rvc
    c.sub x13, x12
    .option pop
L1861:
    sltiu x17, x14, -930
L1862:
    .option push
    .option rvc
    c.srli x15, 3
    .option pop
L1863:
    remu x17, x28, x20
L1864:
    add x27, x17, x17
L1865:
    rem x23, x17, x27
L1866:
    sh x27, 1300(x8)
L1867:
    lb x20, 433(x8)
L1868:
    addi x27, x20, -2007
L1869:
    or x24, x20, x3
L1870:
    bgeu x12, x6, L1873
L1871:
    bge x27, x24, L1872
L1872:
    beq x27, x18, L1874
L1873:
    .option push
    .option rvc
    c.srai x11, 1
    .option pop
L1874:
    .option push
    .option rvc
    c.slli x16, 10
    .option pop
L1875:
    rem x16, x28, x25
L1876:
    call leaf0
L1877:
    slt x19, x11, x5
L1878:
    .option push
    .option rvc
    c.srli x14, 31
    .option pop
L1879:
    sh x19, 1132(x9)
L1880:
    sra x26, x19, x15
L1881:
    lbu x26, 1679(x9)
L1882:
    sra x17, x26, x26
L1883:
    sub x14, x26, x29
L1884:
    bne x19, x20, L1888
L1885:
    .option push
    .option rvc
    c.j L1887
    .option pop
L1886:
    srl x6, x14, x17
L1887:
    xor x14, x17, x17
L1888:
    sb x14, 275(x8)
L1889:
    lb x23, 2019(x8)
L1890:
    .option push
    .option rvc
    c.srli x15, 22
    .option pop
L1891:
    slti x21, x15, -597
L1892:
    srl x21, x7, x21
L1893:
    .option push
    .option rvc
    c.sw x11, 12(x8)
    .option pop
L1894:
    .option push
    .option rvc
    c.mv x24, x26
    .option pop
L1895:
    srli x14, x24, 6
L1896:
    call leaf0
L1897:
    call leaf2
L1898:
    bltu x24, x24, L1901
L1899:
    .option push
    .option rvc
    c.srai x11, 20
    .option pop
L1900:
    lhu x4, 998(x8)
L1901:
    .option push
    .option rvc
    c.or x15, x12
    .option pop
L1902:
    ori x25, x11, -1098
L1903:
    addi x30, x4, -1334
L1904:
    .option push
    .option rvc
    c.xor x12, x8
    .option pop
L1905:
    slti x19, x30, 1711
L1906:
    la x7, L1908
    jr x7
L1907:
    lw x12, 192(x9)
L1908:
    bgeu x12, x25, L1909
L1909:
    lui x23, 0x3e1e9
L1910:
    divu x12, x4, x6
L1911:
    addi x12, x23, -40
L1912:
    sltu x16, x23, x12
L1913:
    .option push
    .option rvc
    c.li x16, -5
    .option pop
L1914:
    .option push
    .option rvc
    c.srai x12, 15
    .option pop
L1915:
    xor x20, x28, x16
L1916:
    divu x20, x20, x30
L1917:
    lhu x30, 1696(x9)
L1918:
    mulh x12, x6, x30
L1919:
    div x14, x7, x30
L1920:
    slt x14, x13, x12
L1921:
    mulhu x14, x14, x14
L1922:
    call leaf0
L1923:
    remu x7, x14, x14
L1924:
    mul x25, x26, x6
L1925:
    lw x6, 1140(x8)
L1926:
    jal x0, L1927
L1927:
    bltu x6, x25, L1931
L1928:
    bltu x6, x25, L1931
L1929:
    la x13, L1930
    jr x13
L1930:
    sll x4, x25, x13
L1931:
    bge x4, x13, L1935
L1932:
    sub x19, x13, x22
L1933:
    div x30, x13, x13
L1934:
    .option push
    .option rvc
    c.beqz x10, L1936
    .option pop
L1935:
    .option push
    .option rvc
    c.add x26, x18
    .option pop
L1936:
    mulh x17, x30, x30
L1937:
    jal x0, L1940
L1938:
    xori x17, x17, -1135
L1939:
    and x17, x17, x19
L1940:
    la x17, L1941
    jr x17
L1941:
    ori x24, x22, 745
L1942:
    ori x10, x6, 782
L1943:
    and x4, x17, x17
L1944:
    div x10, x4, x0
L1945:
    .option push
    .option rvc
    c.or x15, x13
    .option pop
L1946:
    sll x6, x10, x4
L1947:
    srli x26, x14, 3
L1948:
    .option push
    .option rvc
    c.or x15, x8
    .option pop
L1949:
    .option push
    .option rvc
    c.slli x22, 27
    .option pop
L1950:
    .option push
    .option rvc
    c.addi x26, 5
    .option pop
L1951:
    sra x14, x22, x15
L1952:
    lbu x5, 1060(x9)
L1953:
    xor x21, x7, x0
L1954:
    call leaf1
L1955:
    .option push
    .option rvc
    c.bnez x15, L1956
    .option pop
L1956:
    xor x19, x25, x14
L1957:
    and x15, x21, x21
L1958:
    la x21, L1961
    jr x21
L1959:
    .option push
    .option rvc
    c.srli x14, 14
    .option pop
L1960:
    call leaf2
L1961:
    bge x29, x21, L1962
L1962:
    jal x0, L1965
L1963:
    bne x20, x30, L1966
L1964:
    xori x27, x18, -1786
L1965:
    lb x26, 1219(x8)
L1966:
    sltiu x7, x27, 1771
L1967:
    .option push
    .option rvc
    c.andi x12, -10
    .option pop
L1968:
    lw x14, 1744(x8)
L1969:
    ori x25, x7, -1756
L1970:
    srl x5, x14, x12
L1971:
    sll x15, x5, x10
L1972:
    xor x20, x20, x5
L1973:
    slti x31, x29, 665
L1974:
    sw x29, 364(x9)
L1975:
    .option push
    .option rvc
    c.addi x19, 31
    .option pop
L1976:
    srai x19, x4, 15
L1977:
    lw x31, 1384(x9)
L1978:
    .option push
    .option rvc
    c.sub x12, x12
    .option pop
L1979:
    bltu x6, x12, L1980
L1980:
    lhu x21, 454(x9)
L1981:
    jal x0, L1984
L1982:
    jal x0, L1985
L1983:
    sll x7, x18, x15
L1984:
    sltu x6, x26, x21
L1985:
    .option push
    .option rvc
    c.srli x14, 9
    .option pop
L1986:
    call leaf0
L1987:
    .option push
    .option rvc
    c.li x10, -30
    .option pop
L1988:
    slt x31, x29, x26
L1989:
    bgeu x10, x31, L1991
L1990:
    lb x19, 1029(x9)
L1991:
    beq x6, x6, L1993
L1992:
    mulhsu x19, x10, x20
L1993:
    call leaf1
L1994:
    sub x19, x21, x19
L1995:
    .option push
    .option rvc
    c.andi x14, 26
    .option pop
L1996:
    lbu x14, 1729(x8)
L1997:
    lh x19, 470(x9)
L1998:
    .option push
    .option rvc
    c.srli x12, 23
    .option pop
L1999:
    .option push
    .option rvc
    c.lw x12, 20(x9)
    .option pop
L2000:
    call leaf3
L2001:
    add x6, x12, x12
L2002:
    .option push
    .option rvc
    c.beqz x12, L2004
    .option pop
L2003:
    call leaf3
L2004:
    xor x13, x6, x6
L2005:
    mulhsu x5, x6, x12
L2006:
    .option push
    .option rvc
    c.mv x13, x24
    .option pop
L2007:
    srli x31, x13, 22
L2008:
    .option push
    .option rvc
    c.srli x15, 5
    .option pop
L2009:
    lui x31, 0x233a5
L2010:
    .option push
    .option rvc
    c.lw x11, 112(x9)
    .option pop
L2011:
    call leaf2
L2012:
    lb x26, 529(x9)
L2013:
    or x29, x11, x26
L2014:
    ori x29, x26, -1821
L2015:
    sw x29, 436(x8)
L2016:
    lh x29, 1190(x9)
L2017:
    beq x26, x14, L2019
L2018:
    mulhu x18, x4, x29
L2019:
    la x21, L2020
    jr x21
L2020:
    .option push
    .option rvc
    c.lw x10, 4(x9)
    .option pop
L2021:
    sltu x10, x10, x10
L2022:
    and x18, x16, x21
L2023:
    sltu x3, x10, x20
L2024:
    bgeu x10, x18, L2025
L2025:
    divu x16, x10, x24
L2026:
    slt x25, x18, x3
L2027:
    .option push
    .option rvc
    c.beqz x14, L2031
    .option pop
L2028:
    bltu x25, x12, L2031
L2029:
    srl x20, x31, x25
L2030:
    .option push
    .option rvc
    c.and x13, x9
    .option pop
L2031:
    lb x13, 1284(x9)
L2032:
    lbu x7, 1549(x9)
L2033:
    .option push
    .option rvc
    c.li x27, -7
    .option pop
L2034:
    bge x13, x16, L2037
L2035:
    divu x3, x13, x26
L2036:
    divu x28, x7, x3
L2037:
    remu x31, x23, x27
L2038:
    addi x15, x31, -286
L2039:
    bgeu x15, x3, L2040
L2040:
    lbu x15, 1373(x8)
L2041:
    sub x28, x14, x12
L2042:
    .option push
    .option rvc
    c.or x10, x11
    .option pop
L2043:
    .option push
    .option rvc
    c.lw x10, 76(x8)
    .option pop
L2044:
    .option push
    .option rvc
    c.sw x12, 28(x9)
    .option pop
L2045:
    sb x6, 1070(x9)
L2046:
    lb x28, 1986(x8)
L2047:
    sltiu x29, x10, 982
L2048:
    call leaf2
L2049:
    .option push
    .option rvc
    c.sw x12, 48(x8)
    .option pop
L2050:
    lb x17, 1069(x9)
L2051:
    .option push
    .option rvc
    c.add x14, x16
    .option pop
L2052:
    sh x3, 954(x9)
L2053:
    .option push
    .option rvc
    c.sub x12, x11
    .option pop
L2054:
    mul x22, x17, x7
L2055:
    sub x17, x24, x14
L2056:
    sh x0, 1910(x9)
L2057:
    remu x15, x5, x29
L2058:
    and x23, x22, x10
L2059:
    call leaf1
L2060:
    .option push
    .option rvc
    c.sw x15, 68(x8)
    .option pop
L2061:
    blt x22, x15, L2063
L2062:
    srli x18, x23, 27
L2063:
    bne x18, x20, L2064
L2064:
    lui x27, 0x607a6
L2065:
    and x27, x23, x23
L2066:
    .option push
    .option rvc
    c.sub x13, x11
    .option pop
L2067:
    lui x12, 0xcdd31
L2068:
    srli x18, x4, 21
L2069:
    .option push
    .option rvc
    c.mv x18, x30
    .option pop
L2070:
    mul x11, x18, x10
L2071:
    srai x18, x17, 21
L2072:
    slli x6, x7, 9
L2073:
    sra x7, x17, x11
L2074:
    or x25, x6, x7
L2075:
    .option push
    .option rvc
    c.sw x12, 116(x9)
    .option pop
L2076:
    slti x15, x25, -1274
L2077:
    lh x14, 1294(x8)
L2078:
    lbu x15, 1518(x9)
L2079:
    .option push
    .option rvc
    c.xor x15, x10
    .option pop
L2080:
    mul x25, x15, x15
L2081:
    .option push
    .option rvc
    c.srai x13, 13
    .option pop
L2082:
    andi x27, x25, 463
L2083:
    lw x14, 556(x9)
L2084:
    .option push
    .option rvc
    c.bnez x15, L2088
    .option pop
L2085:
    sh x27, 614(x8)
L2086:
    xori x25, x14, 1961
L2087:
    .option push
    .option rvc
    c.slli x16, 5
    .option pop
L2088:
    .option push
    .option rvc
    c.j L2091
    .option pop
L2089:
    .option push
    .option rvc
    c.sub x12, x9
    .option pop
L2090:
    .option push
    .option rvc
    c.sub x12, x9
    .option pop
L2091:
    add x28, x12, x12
L2092:
    blt x0, x7, L2094
L2093:
    .option push
    .option rvc
    c.or x15, x9
    .option pop
L2094:
    .option push
    .option rvc
    c.add x28, x29
    .option pop
L2095:
    .option push
    .option rvc
    c.bnez x15, L2096
    .option pop
L2096:
    .option push
    .option rvc
    c.srli x13, 24
    .option pop
L2097:
    .option push
    .option rvc
    c.bnez x13, L2100
    .option pop
L2098:
    sltiu x5, x13, 591
L2099:
    divu x22, x6, x5
L2100:
    divu x11, x21, x22
L2101:
    .option push
    .option rvc
    c.xor x14, x11
    .option pop
L2102:
    ori x25, x11, -657
L2103:
    beq x25, x14, L2105
L2104:
    andi x20, x14, 1557
L2105:
    lbu x20, 664(x9)
L2106:
    sll x15, x20, x25
L2107:
    .option push
    .option rvc
    c.add x28, x19
    .option pop
L2108:
    .option push
    .option rvc
    c.andi x15, -3
    .option pop
L2109:
    mulhsu x22, x15, x14
L2110:
    sltu x31, x15, x25
L2111:
    .option push
    .option rvc
    c.j L2112
    .option pop
L2112:
    .option push
    .option rvc
    c.xor x15, x14
    .option pop
L2113:
    call leaf2
L2114:
    lh x24, 118(x9)
L2115:
    blt x21, x24, L2116
L2116:
    lh x24, 1338(x8)
L2117:
    lh x13, 1448(x8)
L2118:
    lui x22, 0x1e42e
L2119:
    slt x26, x25, x22
L2120:
    .option push
    .option rvc
    c.xor x11, x10
    .option pop
L2121:
    sltu x5, x22, x26
L2122:
    .option push
    .option rvc
    c.beqz x12, L2124
    .option pop
L2123:
    sub x5, x22, x18
L2124:
    remu x6, x20, x5
L2125:
    .option push
    .option rvc
    c.j L2126
    .option pop
L2126:
    bgeu x5, x6, L2127
L2127:
    sb x5, 1575(x9)
L2128:
    bltu x5, x5, L2132
L2129:
    .option push
    .option rvc
    c.srai x12, 23
    .option pop
L2130:
    rem x28, x5, x21
L2131:
    mulh x18, x28, x6
L2132:
    lw x6, 1980(x9)
L2133:
    lhu x3, 1106(x9)
L2134:
    .option push
    .option rvc
    c.mv x27, x14
    .option pop
L2135:
    remu x11, x3, x0
L2136:
    .option push
    .option rvc
    c.addi x13, -10
    .option pop
L2137:
    bne x15, x3, L2139
L2138:
    bne x13, x11, L2142
L2139:
    xori x30, x13, -434
L2140:
    call leaf2
L2141:
    .option push
    .option rvc
    c.add x19, x26
    .option pop
L2142:
    .option push
    .option rvc
    c.srli x14, 26
    .option pop
L2143:
    lh x21, 462(x8)
L2144:
    srl x14, x19, x21
L2145:
    sltu x26, x30, x14
L2146:
    and x24, x21, x21
L2147:
    .option push
    .option rvc
    c.andi x12, -10
    .option pop
L2148:
    bgeu x7, x26, L2152
L2149:
    slt x27, x26, x11
L2150:
    mul x27, x12, x19
L2151:
    lhu x5, 1496(x8)
L2152:
    call leaf0
L2153:
    mulhsu x6, x28, x27
L2154:
    divu x29, x26, x6
L2155:
    sb x13, 1357(x8)
L2156:
    blt x29, x6, L2159
L2157:
    add x22, x29, x6
L2158:
    slti x24, x29, -721
L2159:
    rem x28, x24, x25
L2160:
    addi x13, x24, -1424
L2161:
    lb x12, 951(x9)
L2162:
    lw x29, 872(x9)
L2163:
    call leaf2
L2164:
    blt x13, x12, L2165
L2165:
    beq x12, x29, L2168
L2166:
    sra x15, x29, x12
L2167:
    andi x15, x29, -1464
L2168:
    call leaf2
L2169:
    call leaf0
L2170:
    call leaf1
L2171:
    .option push
    .option rvc
    c.mv x15, x5
    .option pop
L2172:
    sra x15, x15, x21
L2173:
    mul x15, x15, x15
L2174:
    call leaf3
L2175:
    slli x4, x14, 17
L2176:
    add x4, x29, x15
L2177:
    .option push
    .option rvc
    c.add x25, x26
    .option pop
L2178:
    .option push
    .option rvc
    c.j L2179
    .option pop
L2179:
    .option push
    .option rvc
    c.xor x10, x12
    .option pop
L2180:
    .option push
    .option rvc
    c.sw x14, 36(x8)
    .option pop
L2181:
    .option push
    .option rvc
    c.or x12, x11
    .option pop
L2182:
    call leaf2
L2183:
    and x7, x10, x12
L2184:
    lui x22, 0x2ff24
L2185:
    slt x23, x12, x22
L2186:
    .option push
    .option rvc
    c.and x10, x10
    .option pop
L2187:
    sltiu x30, x10, 1802
L2188:
    lw x22, 192(x8)
L2189:
    sw x10, 192(x9)
L2190:
    .option push
    .option rvc
    c.andi x13, -30
    .option pop
L2191:
    sltu x12, x4, x23
L2192:
    addi x24, x12, 495
L2193:
    lw x17, 1460(x8)
L2194:
    srai x3, x12, 27
L2195:
    add x17, x31, x23
L2196:
    or x22, x17, x17
L2197:
    lh x25, 326(x9)
L2198:
    remu x27, x14, x25
L2199:
    lb x15, 1786(x8)
L2200:
    slti x12, x27, -191
L2201:
    .option push
    .option rvc
    c.j L2202
    .option pop
L2202:
    bne x7, x29, L2206
L2203:
    call leaf2
L2204:
    add x12, x27, x12
L2205:
    .option push
    .option rvc
    c.and x10, x14
    .option pop
L2206:
    sltiu x10, x12, 770
L2207:
    add x6, x10, x12
L2208:
    lbu x27, 192(x8)
L2209:
    .option push
    .option rvc
    c.beqz x14, L2210
    .option pop
L2210:
    xori x24, x27, -362
L2211:
    div x31, x17, x27
L2212:
    mulhu x26, x31, x14
L2213:
    ori x25, x24, 821
L2214:
    div x17, x15, x31
L2215:
    rem x17, x25, x10
L2216:
    .option push
    .option rvc
    c.beqz x10, L2220
    .option pop
L2217:
    ori x13, x17, 1338
L2218:
    addi x21, x17, 970
L2219:
    sw x4, 312(x9)
L2220:
    .option push
    .option rvc
    c.sw x13, 72(x9)
    .option pop
L2221:
    sub x14, x24, x13
L2222:
    jal x0, L2225
L2223:
    sll x17, x13, x21
L2224:
    .option push
    .option rvc
    c.xor x15, x8
    .option pop
L2225:
    .option push
    .option rvc
    c.xor x12, x10
    .option pop
L2226:
    xori x7, x12, -156
L2227:
    lw x3, 1808(x9)
L2228:
    .option push
    .option rvc
    c.j L2229
    .option pop
L2229:
    blt x21, x12, L2232
L2230:
    sh x12, 1786(x8)
L2231:
    .option push
    .option rvc
    c.or x15, x12
    .option pop
L2232:
    sra x15, x21, x15
L2233:
    sb x3, 1640(x8)
L2234:
    sh x14, 1944(x9)
L2235:
    jal x0, L2238
L2236:
    la x17, L2239
    jr x17
L2237:
    .option push
    .option rvc
    c.slli x21, 25
    .option pop
L2238:
    add x12, x17, x17
L2239:
    la x28, L2240
    jr x28
L2240:
    call leaf3
L2241:
    sub x11, x19, x28
L2242:
    or x3, x11, x28
L2243:
    jal x0, L2246
L2244:
    .option push
    .option rvc
    c.li x30, -9
    .option pop
L2245:
    sltiu x6, x30, -1487
L2246:
    .option push
    .option rvc
    c.j L2248
    .option pop
L2247:
    lb x10, 1341(x8)
L2248:
    addi x24, x26, -454
L2249:
    .option push
    .option rvc
    c.add x21, x27
    .option pop
L2250:
    addi x3, x21, 849
L2251:
    mul x31, x13, x3
L2252:
    slti x18, x24, -1683
L2253:
    .option push
    .option rvc
    c.xor x15, x14
    .option pop
L2254:
    sub x11, x19, x18
L2255:
    add x6, x11, x18
L2256:
    add x14, x15, x6
L2257:
    add x6, x20, x3
L2258:
    sb x6, 297(x9)
L2259:
    slt x10, x14, x14
L2260:
    .option push
    .option rvc
    c.j L2263
    .option pop
L2261:
    jal x0, L2262
L2262:
    bne x19, x21, L2263
L2263:
    bltu x10, x6, L2266
L2264:
    call leaf1
L2265:
    lw x17, 1632(x8)
L2266:
    xor x16, x10, x23
L2267:
    sltiu x16, x17, 795
L2268:
    lw x23, 672(x8)
L2269:
    div x28, x23, x16
L2270:
    lb x6, 874(x8)
L2271:
    sh x5, 436(x9)
L2272:
    .option push
    .option rvc
    c.or x13, x14
    .option pop
L2273:
    sw x6, 1848(x8)
L2274:
    srl x10, x28, x6
L2275:
    slli x25, x13, 10
L2276:
    ori x27, x25, 1101
L2277:
    .option push
    .option rvc
    c.srli x10, 12
    .option pop
L2278:
    .option push
    .option rvc
    c.or x10, x8
    .option pop
L2279:
    call leaf0
L2280:
    .option push
    .option rvc
    c.slli x10, 23
    .option pop
L2281:
    .option push
    .option rvc
    c.andi x11, 3
    .option pop
L2282:
    srli x3, x10, 13
L2283:
    blt x11, x3, L2287
L2284:
    bge x3, x11, L2287
L2285:
    div x27, x3, x15
L2286:
    la x26, L2287
    jr x26
L2287:
    lhu x26, 746(x8)
L2288:
    sh x19, 934(x8)
L2289:
    bgeu x27, x26, L2293
L2290:
    sll x28, x27, x26
L2291:
    .option push
    .option rvc
    c.srai x10, 17
    .option pop
L2292:
    .option push
    .option rvc
    c.sub x11, x14
    .option pop
L2293:
    sra x27, x11, x28
L2294:
    remu x27, x11, x10
L2295:
    sh x27, 1874(x8)
L2296:
    blt x27, x27, L2300
L2297:
    sw x27, 312(x9)
L2298:
    ori x16, x14, -1344
L2299:
    sub x23, x27, x27
L2300:
    .option push
    .option rvc
    c.addi x30, -31
    .option pop
L2301:
    .option push
    .option rvc
    c.srai x12, 13
    .option pop
L2302:
    .option push
    .option rvc
    c.sub x11, x14
    .option pop
L2303:
    .option push
    .option rvc
    c.or x11, x14
    .option pop
L2304:
    xor x21, x12, x12
L2305:
    blt x16, x11, L2308
L2306:
    srl x27, x21, x4
L2307:
    andi x23, x13, 1096
L2308:
    slt x22, x27, x21
L2309:
    lw x22, 820(x8)
L2310:
    xor x30, x7, x22
L2311:
    ori x27, x22, 387
L2312:
    lb x5, 394(x9)
L2313:
    or x14, x30, x27
L2314:
    .option push
    .option rvc
    c.sub x15, x9
    .option pop
L2315:
    sw x15, 1392(x8)
L2316:
    xor x24, x15, x14
L2317:
    .option push
    .option rvc
    c.j L2319
    .option pop
L2318:
    srl x11, x14, x4
L2319:
    bltu x11, x15, L2320
L2320:
    sll x7, x23, x15
L2321:
    sw x20, 116(x9)
L2322:
    call leaf3
L2323:
    srl x20, x24, x7
L2324:
    lhu x13, 964(x8)
L2325:
    sll x18, x20, x13
L2326:
    srli x5, x6, 27
L2327:
    call leaf3
L2328:
    bne x19, x13, L2330
L2329:
    add x16, x13, x12
L2330:
    .option push
    .option rvc
    c.addi x10, -15
    .option pop
L2331:
    bgeu x5, x10, L2332
L2332:
    jal x0, L2335
L2333:
    call leaf1
L2334:
    xor x3, x16, x5
L2335:
    slt x16, x21, x6
L2336:
    la x27, L2339
    jr x27
L2337:
    bne x0, x13, L2340
L2338:
    andi x20, x27, 1780
L2339:
    la x7, L2340
    jr x7
L2340:
    mulh x10, x28, x0
L2341:
    call leaf0
L2342:
    call leaf3
L2343:
    jal x0, L2345
L2344:
    lhu x29, 496(x8)
L2345:
    slli x4, x29, 29
L2346:
    la x29, L2347
    jr x29
L2347:
    .option push
    .option rvc
    c.mv x16, x16
    .option pop
L2348:
    .option push
    .option rvc
    c.li x10, -11
    .option pop
L2349:
    lhu x26, 532(x9)
L2350:
    blt x26, x26, L2351
L2351:
    ori x15, x10, 1619
L2352:
    .option push
    .option rvc
    c.add x4, x6
    .option pop
L2353:
    rem x4, x26, x15
L2354:
    .option push
    .option rvc
    c.j L2355
    .option pop
L2355:
    sh x7, 1102(x8)
L2356:
    .option push
    .option rvc
    c.sub x11, x14
    .option pop
L2357:
    mul x15, x4, x11
L2358:
    .option push
    .option rvc
    c.srai x15, 28
    .option pop
L2359:
    bgeu x15, x16, L2363
L2360:
    lhu x15, 342(x9)
L2361:
    ori x28, x0, -1785
L2362:
    .option push
    .option rvc
    c.and x13, x10
    .option pop
L2363:
    .option push
    .option rvc
    c.xor x10, x13
    .option pop
L2364:
    xor x21, x28, x5
L2365:
    .option push
    .option rvc
    c.li x17, -14
    .option pop
L2366:
    bgeu x13, x15, L2369
L2367:
    lw x17, 1200(x9)
L2368:
    .option push
    .option rvc
    c.xor x15, x14
    .option pop
L2369:
    blt x15, x26, L2371
L2370:
    srli x10, x6, 31
L2371:
    add x10, x15, x10
L2372:
    .option push
    .option rvc
    c.sw x13, 56(x9)
    .option pop
L2373:
    lh x20, 186(x8)
L2374:
    addi x16, x20, -731
L2375:
    .option push
    .option rvc
    c.slli x16, 5
    .option pop
L2376:
    .option push
    .option rvc
    c.and x10, x9
    .option pop
L2377:
    mul x14, x10, x16
L2378:
    lhu x18, 992(x8)
L2379:
    ori x14, x28, -1131
L2380:
    sh x14, 544(x8)
L2381:
    ori x18, x24, 820
L2382:
    .option push
    .option rvc
    c.bnez x15, L2386
    .option pop
L2383:
    .option push
    .option rvc
    c.lw x10, 88(x8)
    .option pop
L2384:
    sltu x29, x19, x19
L2385:
    call leaf2
L2386:
    lh x29, 1394(x8)
L2387:
    lw x25, 596(x8)
L2388:
    ori x20, x29, -253
L2389:
    .option push
    .option rvc
    c.or x14, x11
    .option pop
L2390:
    sb x20, 2011(x8)
L2391:
    .option push
    .option rvc
    c.or x13, x14
    .option pop
L2392:
    la x7, L2395
    jr x7
L2393:
    sltiu x10, x13, -850
L2394:
    andi x10, x23, 98
L2395:
    .option push
    .option rvc
    c.addi x19, -21
    .option pop
L2396:
    .option push
    .option rvc
    c.xor x13, x10
    .option pop
L2397:
    call leaf0
L2398:
    sb x18, 760(x8)
L2399:
    .option push
    .option rvc
    c.srai x12, 28
    .option pop
L2400:
    mulh x4, x12, x12
L2401:
    slli x22, x4, 13
L2402:
    .option push
    .option rvc
    c.and x15, x13
    .option pop
L2403:
    beq x22, x15, L2407
L2404:
    blt x4, x22, L2407
L2405:
    xor x18, x22, x15
L2406:
    sw x15, 120(x9)
L2407:
    .option push
    .option rvc
    c.sub x11, x10
    .option pop
L2408:
    .option push
    .option rvc
    c.andi x11, 1
    .option pop
L2409:
    sltu x7, x12, x11
L2410:
    sb x11, 303(x8)
L2411:
    srl x17, x11, x7
L2412:
    andi x24, x26, 152
L2413:
    lhu x22, 1914(x9)
L2414:
    sw x17, 1196(x8)
L2415:
    .option push
    .option rvc
    c.srli x15, 1
    .option pop
L2416:
    srai x15, x15, 14
L2417:
    .option push
    .option rvc
    c.add x4, x19
    .option pop
L2418:
    .option push
    .option rvc
    c.add x28, x24
    .option pop
L2419:
    la x30, L2422
    jr x30
L2420:
    .option push
    .option rvc
    c.sub x13, x8
    .option pop
L2421:
    la x11, L2423
    jr x11
L2422:
    la x10, L2423
    jr x10
L2423:
    .option push
    .option rvc
    c.or x12, x8
    .option pop
L2424:
    .option push
    .option rvc
    c.mv x12, x21
    .option pop
L2425:
    .option push
    .option rvc
    c.li x13, 25
    .option pop
L2426:
    la x17, L2427
    jr x17
L2427:
    .option push
    .option rvc
    c.addi x13, -31
    .option pop
L2428:
    add x12, x28, x13
L2429:
    srli x4, x13, 11
L2430:
    lb x14, 1095(x9)
L2431:
    div x11, x22, x16
L2432:
    sltiu x17, x4, 1362
L2433:
    andi x17, x17, 1469
L2434:
    lhu x22, 1670(x8)
L2435:
    andi x15, x17, -264
L2436:
    lui x16, 0xac5f4
L2437:
    la x20, L2438
    jr x20
L2438:
    la x5, L2441
    jr x5
L2439:
    or x21, x12, x3
L2440:
    srl x25, x21, x21
L2441:
    .option push
    .option rvc
    c.lw x13, 116(x8)
    .option pop
L2442:
    lw x23, 1440(x9)
L2443:
    divu x18, x13, x0
L2444:
    sw x18, 1456(x9)
L2445:
    call leaf0
L2446:
    .option push
    .option rvc
    c.and x11, x14
    .option pop
L2447:
    addi x29, x23, -284
L2448:
    lhu x19, 634(x9)
L2449:
    add x17, x19, x7
L2450:
    and x21, x19, x21
L2451:
    .option push
    .option rvc
    c.add x5, x11
    .option pop
L2452:
    lw x12, 108(x9)
L2453:
    .option push
    .option rvc
    c.slli x14, 30
    .option pop
L2454:
    srli x18, x14, 4
L2455:
    sltu x26, x26, x22
L2456:
    .option push
    .option rvc
    c.sub x10, x9
    .option pop
L2457:
    .option push
    .option rvc
    c.mv x5, x28
    .option pop
L2458:
    sh x10, 1492(x9)
L2459:
    .option push
    .option rvc
    c.andi x15, -18
    .option pop
L2460:
    la x10, L2462
    jr x10
L2461:
    .option push
    .option rvc
    c.srli x14, 24
    .option pop
L2462:
    call leaf3
L2463:
    and x25, x15, x3
L2464:
    remu x25, x10, x14
L2465:
    bgeu x24, x25, L2468
L2466:
    slti x11, x31, 1027
L2467:
    .option push
    .option rvc
    c.addi x24, 1
    .option pop
L2468:
    bne x25, x24, L2471
L2469:
    .option push
    .option rvc
    c.and x15, x13
    .option pop
L2470:
    sltu x15, x15, x25
L2471:
    .option push
    .option rvc
    c.addi x14, -25
    .option pop
L2472:
    mulh x18, x12, x14
L2473:
    xor x22, x15, x10
L2474:
    .option push
    .option rvc
    c.mv x7, x16
    .option pop
L2475:
    bge x0, x19, L2479
L2476:
    call leaf1
L2477:
    lhu x11, 1834(x9)
L2478:
    .option push
    .option rvc
    c.srai x15, 5
    .option pop
L2479:
    .option push
    .option rvc
    c.beqz x10, L2482
    .option pop
L2480:
    lui x24, 0x7c944
L2481:
    lhu x30, 2012(x9)
L2482:
    mulh x24, x15, x24
L2483:
    call leaf3
L2484:
    .option push
    .option rvc
    c.xor x13, x12
    .option pop
L2485:
    srai x12, x10, 17
L2486:
    .option push
    .option rvc
    c.andi x14, 24
    .option pop
L2487:
    bge x12, x14, L2491
L2488:
    lw x7, 1704(x9)
L2489:
    srai x3, x21, 13
L2490:
    .option push
    .option rvc
    c.xor x12, x9
    .option pop
L2491:
    slt x12, x7, x7
L2492:
    lhu x21, 1218(x9)
L2493:
    .option push
    .option rvc
    c.bnez x12, L2495
    .option pop
L2494:
    ori x23, x17, -344
L2495:
    .option push
    .option rvc
    c.or x13, x12
    .option pop
L2496:
    .option push
    .option rvc
    c.andi x11, 10
    .option pop
L2497:
    remu x25, x24, x10
L2498:
    bne x13, x25, L2499
L2499:
    bge x25, x16, L2503
L2500:
    call leaf2
L2501:
    sll x16, x7, x25
L2502:
    .option push
    .option rvc
    c.add x16, x23
    .option pop
L2503:
    .option push
    .option rvc
    c.j L2505
    .option pop
L2504:
    sb x25, 301(x8)
L2505:
    ori x29, x16, -631
L2506:
    la x26, L2509
    jr x26
L2507:
    sw x29, 196(x9)
L2508:
    jal x0, L2510
L2509:
    lh x4, 1046(x8)
L2510:
    .option push
    .option rvc
    c.or x13, x11
    .option pop
L2511:
    .option push
    .option rvc
    c.addi x13, -15
    .option pop
L2512:
    call leaf3
L2513:
    lbu x22, 449(x9)
L2514:
    srai x22, x13, 31
L2515:
    bltu x19, x18, L2519
L2516:
    beq x22, x22, L2517
L2517:
    remu x19, x22, x22
L2518:
    lbu x6, 1132(x9)
L2519:
    .option push
    .option rvc
    c.addi x23, 1
    .option pop
L2520:
    jal x0, L2523
L2521:
    .option push
    .option rvc
    c.or x12, x11
    .option pop
L2522:
    .option push
    .option rvc
    c.li x21, -3
    .option pop
L2523:
    lb x26, 1325(x9)
L2524:
    bge x21, x21, L2525
L2525:
    .option push
    .option rvc
    c.srli x13, 30
    .option pop
L2526:
    srai x17, x26, 26
L2527:
    sltiu x15, x19, 1318
L2528:
    bltu x15, x13, L2530
L2529:
    la x12, L2532
    jr x12
L2530:
    .option push
    .option rvc
    c.li x15, 5
    .option pop
L2531:
    add x20, x29, x15
L2532:
    sub x13, x12, x15
L2533:
    sh x13, 1938(x8)
L2534:
    lui x17, 0xa3585
L2535:
    ori x19, x20, -1115
L2536:
    .option push
    .option rvc
    c.addi x31, -3
    .option pop
L2537:
    lui x6, 0x2843
L2538:
    slt x17, x6, x10
L2539:
    srl x22, x6, x6
L2540:
    .option push
    .option rvc
    c.lw x15, 88(x9)
    .option pop
L2541:
    .option push
    .option rvc
    c.srai x15, 28
    .option pop
L2542:
    mul x18, x10, x24
L2543:
    srl x27, x15, x31
L2544:
    bltu x16, x27, L2548
L2545:
    slti x25, x15, -1979
L2546:
    lbu x25, 159(x9)
L2547:
    .option push
    .option rvc
    c.j L2549
    .option pop
L2548:
    addi x24, x25, 1185
L2549:
    call leaf1
L2550:
    slli x11, x25, 5
L2551:
    .option push
    .option rvc
    c.mv x15, x28
    .option pop
L2552:
    slti x21, x11, -1871
L2553:
    blt x15, x6, L2557
L2554:
    lhu x26, 224(x9)
L2555:
    lbu x17, 1619(x9)
L2556:
    addi x14, x20, 452
L2557:
    sltiu x14, x24, 650
L2558:
    mulh x17, x10, x14
L2559:
    jal x0, L2560
L2560:
    .option push
    .option rvc
    c.lw x13, 56(x9)
    .option pop
L2561:
    mul x22, x13, x6
L2562:
    mulhu x13, x17, x13
L2563:
    lw x18, 2020(x9)
L2564:
    lh x11, 1862(x9)
L2565:
    and x24, x0, x11
L2566:
    .option push
    .option rvc
    c.add x26, x15
    .option pop
L2567:
    lui x31, 0x78b52
L2568:
    srl x28, x26, x23
L2569:
    lbu x15, 234(x9)
L2570:
    .option push
    .option rvc
    c.beqz x10, L2572
    .option pop
L2571:
    sw x0, 524(x9)
L2572:
    addi x15, x15, 1770
L2573:
    div x25, x24, x15
L2574:
    xori x18, x25, 1892
L2575:
    beq x23, x25, L2577
L2576:
    .option push
    .option rvc
    c.add x17, x28
    .option pop
L2577:
    .option push
    .option rvc
    c.mv x3, x28
    .option pop
L2578:
    mulhsu x3, x3, x17
L2579:
    sltiu x19, x3, 1019
L2580:
    .option push
    .option rvc
    c.or x13, x15
    .option pop
L2581:
    la x27, L2582
    jr x27
L2582:
    lhu x10, 1844(x9)
L2583:
    bgeu x12, x28, L2584
L2584:
    remu x27, x6, x31
L2585:
    .option push
    .option rvc
    c.sub x10, x10
    .option pop
L2586:
    bgeu x29, x27, L2587
L2587:
    blt x10, x10, L2589
L2588:
    lb x24, 1558(x9)
L2589:
    slt x24, x19, x29
L2590:
    lw x24, 36(x9)
L2591:
    .option push
    .option rvc
    c.and x15, x11
    .option pop
L2592:
    add x14, x15, x15
L2593:
    lhu x28, 764(x8)
L2594:
    sra x24, x28, x26
L2595:
    .option push
    .option rvc
    c.add x24, x3
    .option pop
L2596:
    xor x24, x23, x6
L2597:
    sltiu x24, x7, -1191
L2598:
    andi x17, x24, -30
L2599:
    slt x18, x7, x27
L2600:
    bltu x24, x10, L2603
L2601:
    addi x26, x4, 1448
L2602:
    srl x13, x20, x23
L2603:
    .option push
    .option rvc
    c.add x27, x15
    .option pop
L2604:
    sb x26, 1483(x8)
L2605:
    .option push
    .option rvc
    c.mv x27, x22
    .option pop
L2606:
    .option push
    .option rvc
    c.bnez x13, L2610
    .option pop
L2607:
    mul x3, x26, x19
L2608:
    sw x0, 756(x8)
L2609:
    lui x28, 0x16e75
L2610:
    sltiu x24, x4, 1668
L2611:
    slli x24, x28, 11
L2612:
    .option push
    .option rvc
    c.srli x11, 17
    .option pop
L2613:
    call leaf3
L2614:
    mul x19, x11, x24
L2615:
    .option push
    .option rvc
    c.beqz x13, L2617
    .option pop
L2616:
    or x6, x24, x13
L2617:
    beq x6, x11, L2619
L2618:
    la x7, L2620
    jr x7
L2619:
    .option push
    .option rvc
    c.sw x14, 60(x9)
    .option pop
L2620:
    sltiu x23, x7, 279
L2621:
    and x26, x0, x6
L2622:
    srli x26, x26, 5
L2623:
    .option push
    .option rvc
    c.sub x14, x8
    .option pop
L2624:
    sub x4, x26, x26
L2625:
    .option push
    .option rvc
    c.j L2628
    .option pop
L2626:
    add x26, x26, x4
L2627:
    lh x26, 1622(x8)
L2628:
    call leaf1
L2629:
    ori x27, x26, 1193
L2630:
    sra x29, x26, x13
L2631:
    la x24, L2632
    jr x24
L2632:
    sltiu x3, x29, 1297
L2633:
    .option push
    .option rvc
    c.j L2635
    .option pop
L2634:
    sltiu x3, x3, 457
L2635:
    lh x3, 360(x9)
L2636:
    blt x3, x31, L2638
L2637:
    srli x27, x3, 9
L2638:
    lbu x27, 1655(x9)
L2639:
    sltiu x27, x27, -1187
L2640:
    add x25, x24, x31
L2641:
    .option push
    .option rvc
    c.sw x15, 60(x8)
    .option pop
L2642:
    .option push
    .option rvc
    c.li x12, 21
    .option pop
L2643:
    or x20, x25, x21
L2644:
    sub x7, x20, x29
L2645:
    sltu x27, x7, x0
L2646:
    .option push
    .option rvc
    c.sw x12, 28(x8)
    .option pop
L2647:
    slt x20, x23, x27
L2648:
    sw x7, 1344(x9)
L2649:
    beq x20, x27, L2652
L2650:
    .option push
    .option rvc
    c.mv x15, x10
    .option pop
L2651:
    .option push
    .option rvc
    c.bnez x10, L2654
    .option pop
L2652:
    slli x24, x27, 31
L2653:
    xor x24, x20, x17
L2654:
    bgeu x15, x15, L2657
L2655:
    .option push
    .option rvc
    c.sub x13, x13
    .option pop
L2656:
    rem x6, x25, x0
L2657:
    la x6, L2660
    jr x6
L2658:
    .option push
    .option rvc
    c.bnez x15, L2661
    .option pop
L2659:
    lbu x16, 1349(x8)
L2660:
    or x27, x6, x16
L2661:
    lw x5, 1332(x9)
L2662:
    lui x16, 0xd7c23
L2663:
    .option push
    .option rvc
    c.sub x10, x15
    .option pop
L2664:
    .option push
    .option rvc
    c.and x15, x14
    .option pop
L2665:
    xor x11, x22, x10
L2666:
    mulh x11, x15, x4
L2667:
    bltu x11, x28, L2671
L2668:
    .option push
    .option rvc
    c.beqz x15, L2672
    .option pop
L2669:
    andi x13, x0, 1962
L2670:
    addi x24, x11, 1722
L2671:
    beq x19, x13, L2673
L2672:
    .option push
    .option rvc
    c.add x7, x25
    .option pop
L2673:
    mulhu x7, x0, x19
L2674:
    lb x21, 2(x9)
L2675:
    .option push
    .option rvc
    c.srai x11, 27
    .option pop
L2676:
    lbu x5, 800(x8)
L2677:
    sra x23, x27, x11
L2678:
    .option push
    .option rvc
    c.srli x13, 9
    .option pop
L2679:
    lh x13, 1010(x9)
L2680:
    .option push
    .option rvc
    c.andi x11, 0
    .option pop
L2681:
    sh x13, 188(x8)
L2682:
    lh x16, 1700(x8)
L2683:
    .option push
    .option rvc
    c.j L2685
    .option pop
L2684:
    lb x22, 1677(x8)
L2685:
    and x30, x16, x11
L2686:
    slti x6, x16, -1941
L2687:
    lui x6, 0x65baa
L2688:
    sltu x26, x10, x6
L2689:
    .option push
    .option rvc
    c.srai x13, 10
    .option pop
L2690:
    .option push
    .option rvc
    c.srai x13, 6
    .option pop
L2691:
    sw x13, 592(x8)
L2692:
    or x21, x13, x17
L2693:
    srli x11, x13, 26
L2694:
    sw x28, 676(x8)
L2695:
    bge x13, x11, L2698
L2696:
    lh x11, 1200(x8)
L2697:
    bgeu x29, x11, L2701
L2698:
    .option push
    .option rvc
    c.mv x20, x10
    .option pop
L2699:
    lhu x11, 158(x9)
L2700:
    la x17, L2701
    jr x17
L2701:
    .option push
    .option rvc
    c.sub x12, x13
    .option pop
L2702:
    srli x29, x17, 29
L2703:
    andi x13, x12, -409
L2704:
    srl x10, x13, x5
L2705:
    mulhsu x10, x4, x13
L2706:
    .option push
    .option rvc
    c.srli x10, 29
    .option pop
L2707:
    sll x10, x10, x10
L2708:
    srli x28, x10, 3
L2709:
    lh x28, 50(x8)
L2710:
    sll x28, x31, x13
L2711:
    mulhu x28, x28, x28
L2712:
    lhu x11, 222(x8)
L2713:
    ori x12, x30, -1595
L2714:
    bge x25, x12, L2718
L2715:
    slt x20, x28, x11
L2716:
    rem x30, x20, x20
L2717:
    .option push
    .option rvc
    c.or x13, x12
    .option pop
L2718:
    .option push
    .option rvc
    c.j L2721
    .option pop
L2719:
    sw x5, 972(x9)
L2720:
    and x6, x20, x21
L2721:
    slt x10, x20, x13
L2722:
    or x7, x4, x10
L2723:
    srai x7, x24, 14
L2724:
    .option push
    .option rvc
    c.j L2726
    .option pop
L2725:
    srai x7, x7, 11
L2726:
    .option push
    .option rvc
    c.add x22, x17
    .option pop
L2727:
    lh x22, 1606(x9)
L2728:
    .option push
    .option rvc
    c.add x22, x5
    .option pop
L2729:
    blt x6, x30, L2733
L2730:
    .option push
    .option rvc
    c.lw x12, 76(x8)
    .option pop
L2731:
    mulhsu x13, x31, x6
L2732:
    .option push
    .option rvc
    c.mv x15, x17
    .option pop
L2733:
    or x29, x13, x12
L2734:
    .option push
    .option rvc
    c.sw x12, 4(x9)
    .option pop
L2735:
    bltu x3, x29, L2739
L2736:
    .option push
    .option rvc
    c.add x23, x28
    .option pop
L2737:
    lb x30, 1728(x9)
L2738:
    lui x7, 0xb1bdf
L2739:
    sltiu x15, x15, 883
L2740:
    call leaf3
L2741:
    .option push
    .option rvc
    c.andi x15, -4
    .option pop
L2742:
    .option push
    .option rvc
    c.beqz x12, L2746
    .option pop
L2743:
    call leaf2
L2744:
    .option push
    .option rvc
    c.slli x15, 19
    .option pop
L2745:
    bne x15, x10, L2746
L2746:
    sltu x23, x15, x16
L2747:
    sltiu x23, x15, 450
L2748:
    .option push
    .option rvc
    c.andi x11, -21
    .option pop
L2749:
    srli x11, x12, 0
L2750:
    slt x25, x16, x11
L2751:
    sltu x31, x25, x5
L2752:
    sw x25, 524(x9)
L2753:
    addi x31, x31, 1360
L2754:
    xor x22, x31, x4
L2755:
    mulhu x17, x31, x20
L2756:
    srli x15, x31, 23
L2757:
    la x18, L2759
    jr x18
L2758:
    mulh x17, x15, x6
L2759:
    .option push
    .option rvc
    c.li x16, 3
    .option pop
L2760:
    or x6, x18, x17
L2761:
    .option push
    .option rvc
    c.and x10, x12
    .option pop
L2762:
    add x15, x6, x6
L2763:
    .option push
    .option rvc
    c.andi x13, -20
    .option pop
L2764:
    xori x5, x10, -143
L2765:
    beq x5, x14, L2768
L2766:
    sltu x28, x5, x13
L2767:
    and x25, x28, x20
L2768:
    .option push
    .option rvc
    c.andi x13, -15
    .option pop
L2769:
    srai x13, x25, 25
L2770:
    or x21, x26, x0
L2771:
    slti x25, x27, 1808
L2772:
    sh x29, 936(x9)
L2773:
    or x28, x11, x13
L2774:
    sh x12, 638(x8)
L2775:
    bltu x14, x21, L2776
L2776:
    srl x7, x25, x25
L2777:
    ori x25, x17, 792
L2778:
    or x16, x25, x20
L2779:
    .option push
    .option rvc
    c.or x12, x9
    .option pop
L2780:
    and x29, x0, x0
L2781:
    .option push
    .option rvc
    c.addi x13, -11
    .option pop
L2782:
    mulhsu x18, x29, x29
L2783:
    .option push
    .option rvc
    c.xor x10, x8
    .option pop
L2784:
    srai x10, x15, 22
L2785:
    srai x25, x25, 0
L2786:
    la x4, L2789
    jr x4
L2787:
    slti x23, x4, -962
L2788:
    remu x11, x23, x23
L2789:
    lbu x16, 641(x8)
L2790:
    xor x16, x11, x24
L2791:
    .option push
    .option rvc
    c.xor x12, x11
    .option pop
L2792:
    bgeu x16, x10, L2793
L2793:
    bne x12, x16, L2795
L2794:
    bltu x16, x12, L2797
L2795:
    bltu x12, x16, L2796
L2796:
    sltiu x21, x12, -761
L2797:
    la x17, L2800
    jr x17
L2798:
    lb x17, 616(x9)
L2799:
    sltu x6, x17, x3
L2800:
    .option push
    .option rvc
    c.j L2802
    .option pop
L2801:
    addi x27, x17, -403
L2802:
    .option push
    .option rvc
    c.j L2803
    .option pop
L2803:
    and x21, x17, x26
L2804:
    mul x31, x21, x27
L2805:
    .option push
    .option rvc
    c.lw x11, 48(x8)
    .option pop
L2806:
    .option push
    .option rvc
    c.sw x11, 0(x8)
    .option pop
L2807:
    .option push
    .option rvc
    c.sub x15, x11
    .option pop
L2808:
    lhu x31, 1784(x9)
L2809:
    xori x15, x31, -1396
L2810:
    srl x21, x29, x27
L2811:
    and x21, x28, x15
L2812:
    .option push
    .option rvc
    c.mv x21, x23
    .option pop
L2813:
    call leaf2
L2814:
    mul x20, x21, x29
L2815:
    lw x12, 2004(x9)
L2816:
    .option push
    .option rvc
    c.slli x12, 5
    .option pop
L2817:
    call leaf0
L2818:
    lbu x23, 1280(x9)
L2819:
    bltu x12, x23, L2821
L2820:
    xori x18, x12, -1971
L2821:
    sltu x27, x18, x18
L2822:
    slt x15, x15, x21
L2823:
    srl x31, x27, x15
L2824:
    srai x11, x31, 12
L2825:
    .option push
    .option rvc
    c.slli x11, 11
    .option pop
L2826:
    .option push
    .option rvc
    c.and x15, x12
    .option pop
L2827:
    sltiu x10, x11, -489
L2828:
    slti x13, x11, 1952
L2829:
    sw x15, 428(x8)
L2830:
    bne x10, x10, L2832
L2831:
    .option push
    .option rvc
    c.addi x13, -24
    .option pop
L2832:
    sll x30, x10, x3
L2833:
    srai x24, x13, 19
L2834:
    lhu x21, 1604(x8)
L2835:
    srli x6, x5, 21
L2836:
    srl x26, x6, x25
L2837:
    addi x24, x4, -1489
L2838:
    lhu x27, 774(x9)
L2839:
    lh x13, 1194(x9)
L2840:
    call leaf2
L2841:
    .option push
    .option rvc
    c.and x14, x8
    .option pop
L2842:
    sltu x11, x14, x27
L2843:
    lbu x22, 382(x8)
L2844:
    srli x10, x27, 7
L2845:
    lhu x17, 1024(x8)
L2846:
    blt x22, x22, L2849
L2847:
    srl x29, x17, x10
L2848:
    lb x29, 1128(x8)
L2849:
    bgeu x3, x17, L2850
L2850:
    .option push
    .option rvc
    c.slli x4, 25
    .option pop
L2851:
    .option push
    .option rvc
    c.srli x10, 23
    .option pop
L2852:
    jal x0, L2854
L2853:
    jal x0, L2856
L2854:
    slt x10, x22, x17
L2855:
    .option push
    .option rvc
    c.addi x10, 21
    .option pop
L2856:
    srli x10, x10, 3
L2857:
    sltu x26, x10, x3
L2858:
    addi x13, x6, 1749
L2859:
    call leaf3
L2860:
    bltu x21, x13, L2863
L2861:
    lw x26, 1348(x9)
L2862:
    .option push
    .option rvc
    c.beqz x11, L2864
    .option pop
L2863:
    .option push
    .option rvc
    c.xor x14, x12
    .option pop
L2864:
    call leaf3
L2865:
    divu x15, x13, x14
L2866:
    bne x17, x26, L2870
L2867:
    .option push
    .option rvc
    c.j L2868
    .option pop
L2868:
    xor x29, x13, x20
L2869:
    beq x14, x13, L2870
L2870:
    .option push
    .option rvc
    c.andi x12, 9
    .option pop
L2871:
    srl x6, x29, x29
L2872:
    add x6, x12, x6
L2873:
    bge x12, x6, L2876
L2874:
    .option push
    .option rvc
    c.xor x13, x8
    .option pop
L2875:
    addi x18, x3, -144
L2876:
    divu x19, x13, x22
L2877:
    blt x18, x18, L2880
L2878:
    lb x23, 1300(x9)
L2879:
    beq x18, x19, L2883
L2880:
    lhu x4, 526(x9)
L2881:
    call leaf0
L2882:
    .option push
    .option rvc
    c.lw x10, 80(x8)
    .option pop
L2883:
    .option push
    .option rvc
    c.srli x15, 23
    .option pop
L2884:
    .option push
    .option rvc
    c.and x12, x11
    .option pop
L2885:
    lh x17, 1566(x8)
L2886:
    xor x5, x17, x12
L2887:
    and x5, x12, x17
L2888:
    .option push
    .option rvc
    c.lw x11, 48(x8)
    .option pop
L2889:
    sh x5, 1236(x8)
L2890:
    lw x16, 1384(x9)
L2891:
    .option push
    .option rvc
    c.j L2894
    .option pop
L2892:
    .option push
    .option rvc
    c.slli x16, 13
    .option pop
L2893:
    addi x5, x7, 266
L2894:
    sb x5, 1664(x9)
L2895:
    la x13, L2897
    jr x13
L2896:
    and x18, x5, x5
L2897:
    bltu x13, x13, L2900
L2898:
    srai x5, x18, 4
L2899:
    .option push
    .option rvc
    c.or x14, x15
    .option pop
L2900:
    .option push
    .option rvc
    c.addi x10, 4
    .option pop
L2901:
    la x11, L2904
    jr x11
L2902:
    lbu x31, 1471(x8)
L2903:
    .option push
    .option rvc
    c.xor x15, x14
    .option pop
L2904:
    lhu x6, 718(x9)
L2905:
    la x4, L2907
    jr x4
L2906:
    srl x13, x25, x6
L2907:
    or x5, x4, x12
L2908:
    or x14, x5, x26
L2909:
    .option push
    .option rvc
    c.srli x15, 9
    .option pop
L2910:
    la x29, L2911
    jr x29
L2911:
    .option push
    .option rvc
    c.or x13, x8
    .option pop
L2912:
    lh x13, 1126(x9)
L2913:
    la x24, L2916
    jr x24
L2914:
    la x13, L2916
    jr x13
L2915:
    la x21, L2916
    jr x21
L2916:
    lui x21, 0x5142d
L2917:
    sltu x24, x21, x13
L2918:
    sltiu x3, x21, -678
L2919:
    sra x30, x17, x18
L2920:
    sw x14, 1816(x9)
L2921:
    la x18, L2922
    jr x18
L2922:
    .option push
    .option rvc
    c.lw x11, 24(x8)
    .option pop
L2923:
    bge x11, x11, L2927
L2924:
    blt x11, x18, L2926
L2925:
    call leaf1
L2926:
    and x18, x11, x30
L2927:
    mul x16, x11, x18
L2928:
    blt x16, x15, L2932
L2929:
    sb x18, 459(x8)
L2930:
    lui x23, 0xd4b00
L2931:
    slt x14, x4, x16
L2932:
    sub x6, x23, x21
L2933:
    call leaf2
L2934:
    mulh x10, x23, x23
L2935:
    sub x25, x23, x24
L2936:
    bne x25, x15, L2937
L2937:
    sltiu x20, x6, 76
L2938:
    .option push
    .option rvc
    c.srli x10, 8
    .option pop
L2939:
    lhu x10, 758(x8)
L2940:
    lhu x10, 1050(x8)
L2941:
    .option push
    .option rvc
    c.lw x11, 52(x9)
    .option pop
L2942:
    beq x10, x30, L2945
L2943:
    lb x12, 1432(x9)
L2944:
    lh x21, 726(x9)
L2945:
    call leaf2
L2946:
    lbu x16, 854(x9)
L2947:
    .option push
    .option rvc
    c.lw x14, 96(x8)
    .option pop
L2948:
    lh x10, 978(x8)
L2949:
    blt x16, x27, L2950
L2950:
    slli x27, x14, 19
L2951:
    call leaf1
L2952:
    .option push
    .option rvc
    c.andi x13, 27
    .option pop
L2953:
    addi x25, x4, -1622
L2954:
    mulhsu x21, x24, x21
L2955:
    bltu x27, x25, L2956
L2956:
    sh x13, 8(x8)
L2957:
    sltu x16, x19, x12
L2958:
    add x25, x15, x21
L2959:
    sra x11, x25, x6
L2960:
    divu x11, x25, x11
L2961:
    call leaf0
L2962:
    bge x11, x11, L2963
L2963:
    .option push
    .option rvc
    c.j L2966
    .option pop
L2964:
    la x31, L2965
    jr x31
L2965:
    sltiu x12, x24, -233
L2966:
    .option push
    .option rvc
    c.add x25, x7
    .option pop
L2967:
    sltiu x6, x27, -429
L2968:
    .option push
    .option rvc
    c.srai x14, 3
    .option pop
L2969:
    bne x6, x4, L2970
L2970:
    sltiu x10, x26, -138
L2971:
    xori x10, x10, 1376
L2972:
    .option push
    .option rvc
    c.and x10, x15
    .option pop
L2973:
    and x24, x14, x12
L2974:
    and x25, x10, x17
L2975:
    .option push
    .option rvc
    c.j L2976
    .option pop
L2976:
    and x3, x25, x17
L2977:
    srl x28, x24, x20
L2978:
    srai x11, x28, 4
L2979:
    .option push
    .option rvc
    c.j L2980
    .option pop
L2980:
    .option push
    .option rvc
    c.lw x10, 92(x9)
    .option pop
L2981:
    srai x28, x10, 14
L2982:
    call leaf1
L2983:
    bne x30, x28, L2987
L2984:
    la x28, L2986
    jr x28
L2985:
    sw x28, 376(x8)
L2986:
    srli x5, x10, 10
L2987:
    beq x6, x28, L2988
L2988:
    lhu x20, 1642(x9)
L2989:
    sltiu x4, x20, -772
L2990:
    .option push
    .option rvc
    c.and x10, x11
    .option pop
L2991:
    bltu x10, x10, L2995
L2992:
    sub x11, x26, x4
L2993:
    sra x19, x4, x22
L2994:
    bgeu x19, x11, L2995
L2995:
    bgeu x6, x25, L2998
L2996:
    bgeu x4, x14, L2997
L2997:
    sub x30, x10, x0
L2998:
    beq x3, x26, L3000
L2999:
    .option push
    .option rvc
    c.xor x14, x14
    .option pop
L3000:
_end:
    j _end
leaf0:
    or x5, x14, x24
    slti x11, x14, -49
    ret
leaf1:
    add x11, x5, x27
    lui x20, 0xa9425
    slt x11, x20, x11
    ret
leaf2:
    sub x17, x11, x19
    xori x3, x17, 1034
    sltiu x12, x20, -1512
    ret
leaf3:
    srai x16, x25, 16
    ret
