# Tuning report 4.4-levels-301-350

Generate -> validate -> booster-free bot -> 4.2 shot/star recommendation -> verification replay. Bot-playtest only; human playtest pending.

| Level | Goal | Wave | Pattern | Seed | Attempts | Bot | Tuned shots | Stars | Verify | Flag | Validator |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 301 | clear | easy | clusters | 1301 | 1 | 13/29 | 24 | [850, 1350, 1750] | WON 13/24 score 1931 | fair | 0 err / 0 warn |
| 302 | clear | medium | columns | 1302 | 1 | 9/31 | 15 | [750, 1150, 1500] | WON 9/15 score 1643 | fair | 0 err / 1 warn |
| 303 | rescue | medium | columns | 106032 | 2 | 8/24 | 13 | [550, 850, 1050] | WON 8/13 score 1188 | fair | 0 err / 0 warn |

Level 303 rejected attempts: #1 seed 1303 trivial_3_shots
| 304 | clear | medium | blocks | 1304 | 1 | 17/31 | 28 | [950, 1450, 1900] | WON 17/28 score 2105 | fair | 0 err / 0 warn |
| 305 | balloons | hard | diagonal | 1305 | 1 | 9/25 | 14 | [650, 950, 1250] | WON 9/14 score 1391 | fair | 0 err / 0 warn |
| 306 | clear | medium | diagonal | 106035 | 2 | 14/31 | 23 | [800, 1300, 1650] | WON 14/23 score 1827 | fair | 0 err / 0 warn |

Level 306 rejected attempts: #1 seed 1306 too_hard_24_of_29
| 307 | rescue | medium | blocks | 1307 | 1 | 6/24 | 10 | [450, 700, 900] | WON 6/10 score 978 | fair | 0 err / 0 warn |
| 308 | clear | medium | columns | 1308 | 1 | 14/30 | 23 | [850, 1350, 1700] | WON 14/23 score 1911 | fair | 0 err / 0 warn |
| 309 | balloons | hard | diagonal | 106038 | 2 | 8/24 | 12 | [500, 750, 1000] | WON 8/12 score 1094 | fair | 0 err / 0 warn |

Level 309 rejected attempts: #1 seed 1309 trivial_3_shots
| 310 | boss | boss | stripes | 210768 | 3 | 21/40 | 29 | [900, 1350, 1750] | WON 21/29 score 1945 | fair | 0 err / 0 warn |

Level 310 rejected attempts: #1 seed 1310 too_hard_27_of_40; #2 seed 106039 too_hard_32_of_40
| 311 | clear | easy | diagonal | 106040 | 2 | 10/29 | 18 | [700, 1100, 1400] | WON 10/18 score 1547 | fair | 0 err / 0 warn |

Level 311 rejected attempts: #1 seed 1311 too_hard_24_of_29
| 312 | clear | medium | stripes | 1312 | 1 | 12/31 | 20 | [750, 1150, 1450] | WON 12/20 score 1620 | fair | 0 err / 0 warn |
| 313 | rescue | medium | blocks | 106042 | 2 | 4/25 | 7 | [200, 300, 350] | WON 4/7 score 413 | fair | 0 err / 1 warn |

Level 313 rejected attempts: #1 seed 1313 trivial_2_shots
| 314 | clear | medium | blocks | 1314 | 1 | 14/31 | 23 | [1000, 1600, 2050] | WON 14/23 score 2262 | fair | 0 err / 1 warn |
| 315 | balloons | hard | stripes | 1315 | 1 | 9/25 | 14 | [550, 850, 1100] | WON 9/14 score 1242 | fair | 0 err / 0 warn |
| 316 | clear | medium | clusters | 1316 | 1 | 11/30 | 18 | [750, 1150, 1450] | WON 11/18 score 1634 | fair | 0 err / 0 warn |
| 317 | rescue | medium | blocks | 1317 | 1 | 10/25 | 16 | [550, 850, 1100] | WON 10/16 score 1195 | fair | 0 err / 0 warn |
| 318 | clear | medium | diagonal | 1318 | 1 | 7/30 | 12 | [650, 1000, 1300] | WON 7/12 score 1429 | fair | 0 err / 1 warn |
| 319 | balloons | hard | rings | 315506 | 4 | 9/24 | 14 | [600, 900, 1150] | WON 9/14 score 1290 | fair | 0 err / 0 warn |

Level 319 rejected attempts: #1 seed 1319 trivial_3_shots; #2 seed 106048 trivial_2_shots; #3 seed 210777 trivial_4_shots
| 320 | boss | boss | clusters | 1320 | 1 | 24/40 | 33 | [950, 1500, 1900] | WON 24/33 score 2129 | fair | 0 err / 0 warn |
| 321 | clear | easy | clusters | 1321 | 1 | 9/29 | 17 | [650, 1050, 1350] | WON 9/17 score 1485 | fair | 0 err / 0 warn |
| 322 | clear | medium | blocks | 1322 | 1 | 17/31 | 28 | [1050, 1600, 2100] | WON 17/28 score 2312 | fair | 0 err / 1 warn |
| 323 | rescue | medium | clusters | 1323 | 1 | 4/25 | 7 | [450, 750, 950] | WON 4/7 score 1049 | fair | 0 err / 0 warn |
| 324 | clear | medium | rings | 1324 | 1 | 13/29 | 21 | [700, 1100, 1450] | WON 13/21 score 1596 | fair | 0 err / 0 warn |
| 325 | balloons | hard | clusters | 106054 | 2 | 7/25 | 11 | [350, 600, 750] | WON 7/11 score 832 | fair | 0 err / 0 warn |

Level 325 rejected attempts: #1 seed 1325 trivial_3_shots
| 326 | clear | medium | diagonal | 1326 | 1 | 12/30 | 20 | [750, 1150, 1450] | WON 12/20 score 1621 | fair | 0 err / 0 warn |
| 327 | rescue | medium | diagonal | 1327 | 1 | 5/24 | 8 | [300, 450, 600] | WON 5/8 score 653 | fair | 0 err / 0 warn |
| 328 | clear | medium | blocks | 210786 | 3 | 16/29 | 26 | [900, 1400, 1800] | WON 16/26 score 2012 | fair | 0 err / 0 warn |

Level 328 rejected attempts: #1 seed 1328 too_hard_23_of_30; #2 seed 106057 too_hard_23_of_31
| 329 | balloons | hard | diagonal | 106058 | 2 | 7/25 | 11 | [550, 850, 1100] | WON 7/11 score 1226 | fair | 0 err / 0 warn |

Level 329 rejected attempts: #1 seed 1329 trivial_4_shots
| 330 | boss | boss | diagonal | 420246 | 5 | 21/34 | 29 | [750, 1150, 1500] | WON 21/29 score 1662 | fair | 0 err / 0 warn |

Level 330 rejected attempts: #1 seed 1330 too_hard_33_of_34; #2 seed 106059 too_hard_35_of_40; #3 seed 210788 too_hard_31_of_40; #4 seed 315517 too_hard_28_of_39
| 331 | clear | easy | columns | 210789 | 3 | 14/29 | 26 | [900, 1400, 1800] | WON 14/26 score 1981 | fair | 0 err / 0 warn |

Level 331 rejected attempts: #1 seed 1331 too_hard_20_of_29; #2 seed 106060 too_hard_19_of_29
| 332 | clear | medium | clusters | 1332 | 1 | 10/30 | 16 | [700, 1100, 1400] | WON 10/16 score 1556 | fair | 0 err / 0 warn |
| 333 | rescue | medium | clusters | 1333 | 1 | 15/24 | 24 | [800, 1250, 1600] | WON 15/24 score 1782 | fair | 0 err / 0 warn |
| 334 | clear | medium | clusters | 1334 | 1 | 10/30 | 16 | [700, 1100, 1450] | WON 10/16 score 1591 | fair | 0 err / 0 warn |
| 335 | balloons | hard | rings | 106064 | 2 | 12/24 | 18 | [600, 900, 1150] | WON 12/18 score 1293 | fair | 0 err / 0 warn |

Level 335 rejected attempts: #1 seed 1335 too_hard_16_of_24
| 336 | clear | medium | stripes | 1336 | 1 | 6/31 | 10 | [600, 950, 1200] | WON 6/10 score 1331 | fair | 0 err / 1 warn |
| 337 | rescue | medium | diagonal | 1337 | 1 | 4/24 | 7 | [300, 450, 550] | WON 4/7 score 633 | fair | 0 err / 0 warn |
| 338 | clear | medium | diagonal | 1338 | 1 | 15/31 | 24 | [800, 1200, 1550] | WON 15/24 score 1723 | fair | 0 err / 0 warn |
| 339 | balloons | hard | columns | 1339 | 1 | 10/25 | 15 | [600, 950, 1200] | WON 10/15 score 1350 | fair | 0 err / 0 warn |
| 340 | boss | boss | diagonal | 839172 | 9 | 22/40 | 30 | [950, 1500, 1900] | WON 22/30 score 2113 | fair | 0 err / 0 warn |

Level 340 rejected attempts: #1 seed 1340 too_hard_27_of_40; #2 seed 106069 too_hard_23_of_34; #3 seed 210798 too_hard_27_of_39; #4 seed 315527 too_hard_27_of_34; #5 seed 420256 too_hard_24_of_34; #6 seed 524985 too_hard_31_of_40; #7 seed 629714 too_hard_29_of_40; #8 seed 734443 too_hard_28_of_34
| 341 | clear | easy | columns | 106070 | 2 | 9/29 | 17 | [750, 1150, 1450] | WON 9/17 score 1629 | fair | 0 err / 1 warn |

Level 341 rejected attempts: #1 seed 1341 too_hard_19_of_29
| 342 | clear | medium | diagonal | 106071 | 2 | 18/31 | 29 | [900, 1400, 1800] | WON 18/29 score 2026 | fair | 0 err / 0 warn |

Level 342 rejected attempts: #1 seed 1342 too_hard_20_of_30
| 343 | rescue | medium | columns | 1343 | 1 | 8/25 | 13 | [350, 550, 750] | WON 8/13 score 809 | fair | 0 err / 0 warn |
| 344 | clear | medium | stripes | 1344 | 1 | 12/30 | 20 | [800, 1200, 1550] | WON 12/20 score 1749 | fair | 0 err / 0 warn |
| 345 | balloons | hard | diagonal | 1345 | 1 | 14/25 | 21 | [700, 1100, 1400] | WON 14/21 score 1573 | fair | 0 err / 0 warn |
| 346 | clear | medium | diagonal | 1346 | 1 | 6/30 | 10 | [600, 900, 1200] | WON 6/10 score 1312 | fair | 0 err / 1 warn |
| 347 | rescue | medium | rings | 106076 | 2 | 6/25 | 10 | [350, 550, 750] | WON 6/10 score 812 | fair | 0 err / 0 warn |

Level 347 rejected attempts: #1 seed 1347 too_hard_18_of_24
| 348 | clear | medium | stripes | 1348 | 1 | 8/30 | 13 | [750, 1150, 1450] | WON 8/13 score 1620 | fair | 0 err / 1 warn |
| 349 | balloons | hard | diagonal | 1349 | 1 | 10/21 | 15 | [600, 900, 1150] | WON 10/15 score 1287 | fair | 0 err / 0 warn |
| 350 | boss | boss | rings | 106079 | 2 | 23/40 | 32 | [900, 1450, 1850] | WON 23/32 score 2048 | fair | 0 err / 0 warn |

Level 350 rejected attempts: #1 seed 1350 too_hard_33_of_40
