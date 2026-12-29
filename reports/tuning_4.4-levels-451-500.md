# Tuning report 4.4-levels-451-500

Generate -> validate -> booster-free bot -> 4.2 shot/star recommendation -> verification replay. Bot-playtest only; human playtest pending.

| Level | Goal | Wave | Pattern | Seed | Attempts | Bot | Tuned shots | Stars | Verify | Flag | Validator |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 451 | clear | easy | columns | 210909 | 3 | 15/25 | 27 | [850, 1350, 1700] | WON 15/27 score 1909 | fair | 0 err / 0 warn |

Level 451 rejected attempts: #1 seed 1451 too_hard_20_of_25; #2 seed 106180 too_hard_21_of_25
| 452 | clear | medium | diagonal | 315639 | 4 | 12/28 | 20 | [750, 1150, 1500] | WON 12/20 score 1665 | fair | 0 err / 0 warn |

Level 452 rejected attempts: #1 seed 1452 too_hard_25_of_29; #2 seed 106181 too_hard_21_of_29; #3 seed 210910 too_hard_24_of_28
| 453 | rescue | medium | clusters | 106182 | 2 | 11/22 | 18 | [650, 1000, 1250] | WON 11/18 score 1396 | fair | 0 err / 0 warn |

Level 453 rejected attempts: #1 seed 1453 too_hard_16_of_21
| 454 | clear | medium | columns | 1454 | 1 | 11/27 | 18 | [700, 1100, 1400] | WON 11/18 score 1542 | fair | 0 err / 0 warn |
| 455 | balloons | hard | diagonal | 1455 | 1 | 8/18 | 12 | [450, 650, 850] | WON 8/12 score 953 | fair | 0 err / 0 warn |
| 456 | clear | medium | clusters | 1456 | 1 | 9/27 | 15 | [700, 1100, 1400] | WON 9/15 score 1558 | fair | 0 err / 1 warn |
| 457 | rescue | medium | rings | 1457 | 1 | 4/21 | 7 | [250, 400, 500] | WON 4/7 score 548 | fair | 0 err / 1 warn |
| 458 | clear | medium | diagonal | 1458 | 1 | 10/27 | 16 | [600, 950, 1250] | WON 10/16 score 1369 | fair | 0 err / 0 warn |
| 459 | balloons | hard | columns | 210917 | 3 | 10/22 | 15 | [550, 850, 1100] | WON 10/15 score 1215 | fair | 0 err / 0 warn |

Level 459 rejected attempts: #1 seed 1459 too_hard_16_of_18; #2 seed 106188 too_hard_16_of_22
| 460 | boss | boss | stripes | 420376 | 10 (fallback) | 26/39 | 36 | [1000, 1550, 2000] | WON 26/36 score 2208 | fair | 0 err / 0 warn |

Level 460 rejected attempts: #1 seed 1460 too_hard_40_of_40; #2 seed 106189 bot_fail_shots_out; #3 seed 210918 bot_fail_shots_out; #4 seed 315647 too_hard_29_of_33; #5 seed 420376 too_hard_26_of_39; #6 seed 525105 too_hard_32_of_33; #7 seed 629834 too_hard_38_of_39; #8 seed 734563 too_hard_36_of_39; #9 seed 839292 too_hard_31_of_40; #10 seed 944021 bot_fail_shots_out
| 461 | clear | easy | clusters | 1461 | 1 | 16/26 | 29 | [900, 1400, 1800] | WON 16/29 score 1986 | fair | 0 err / 0 warn |
| 462 | clear | medium | clusters | 1462 | 1 | 11/29 | 18 | [700, 1100, 1400] | WON 11/18 score 1562 | fair | 0 err / 0 warn |
| 463 | rescue | medium | blocks | 1463 | 1 | 6/21 | 10 | [400, 600, 800] | WON 6/10 score 864 | fair | 0 err / 0 warn |
| 464 | clear | medium | diagonal | 1464 | 1 | 13/28 | 21 | [750, 1200, 1500] | WON 13/21 score 1691 | fair | 0 err / 0 warn |
| 465 | balloons | hard | stripes | 106194 | 2 | 12/22 | 18 | [600, 950, 1200] | WON 12/18 score 1341 | fair | 0 err / 0 warn |

Level 465 rejected attempts: #1 seed 1465 trivial_2_shots
| 466 | clear | medium | diagonal | 315653 | 4 | 10/28 | 16 | [600, 950, 1200] | WON 10/16 score 1343 | fair | 0 err / 0 warn |

Level 466 rejected attempts: #1 seed 1466 too_hard_23_of_28; #2 seed 106195 too_hard_20_of_29; #3 seed 210924 bot_fail_shots_out
| 467 | rescue | medium | diagonal | 1467 | 1 | 11/22 | 18 | [700, 1100, 1400] | WON 11/18 score 1547 | fair | 0 err / 0 warn |
| 468 | clear | medium | diagonal | 1468 | 1 | 9/28 | 15 | [600, 950, 1200] | WON 9/15 score 1352 | fair | 0 err / 0 warn |
| 469 | balloons | hard | rings | 1469 | 1 | 13/22 | 19 | [550, 850, 1100] | WON 13/19 score 1232 | fair | 0 err / 0 warn |
| 470 | boss | boss | clusters | 420386 | 10 (fallback) | 28/39 | 38 | [1100, 1700, 2150] | WON 28/38 score 2395 | fair | 0 err / 0 warn |

Level 470 rejected attempts: #1 seed 1470 bot_fail_shots_out; #2 seed 106199 bot_fail_shots_out; #3 seed 210928 too_hard_29_of_39; #4 seed 315657 too_hard_34_of_39; #5 seed 420386 too_hard_28_of_39; #6 seed 525115 too_hard_29_of_40; #7 seed 629844 bot_fail_shots_out; #8 seed 734573 bot_fail_shots_out; #9 seed 839302 bot_fail_shots_out; #10 seed 944031 too_hard_33_of_33
| 471 | clear | easy | diagonal | 106200 | 2 | 12/26 | 22 | [800, 1200, 1550] | WON 12/22 score 1726 | fair | 0 err / 0 warn |

Level 471 rejected attempts: #1 seed 1471 too_hard_17_of_26
| 472 | clear | medium | diagonal | 106201 | 2 | 9/29 | 15 | [750, 1150, 1450] | WON 9/15 score 1623 | fair | 0 err / 1 warn |

Level 472 rejected attempts: #1 seed 1472 too_hard_29_of_29
| 473 | rescue | medium | stripes | 106202 | 2 | 10/22 | 16 | [600, 950, 1200] | WON 10/16 score 1361 | fair | 0 err / 0 warn |

Level 473 rejected attempts: #1 seed 9392 trivial_2_shots
| 474 | clear | medium | columns | 1474 | 1 | 15/28 | 24 | [850, 1350, 1700] | WON 15/24 score 1914 | fair | 0 err / 0 warn |
| 475 | balloons | hard | clusters | 1475 | 1 | 8/21 | 12 | [400, 600, 800] | WON 8/12 score 872 | fair | 0 err / 0 warn |
| 476 | clear | medium | clusters | 1476 | 1 | 11/26 | 18 | [750, 1150, 1500] | WON 11/18 score 1645 | fair | 0 err / 0 warn |
| 477 | rescue | medium | stripes | 1477 | 1 | 13/21 | 21 | [650, 1050, 1300] | WON 13/21 score 1472 | fair | 0 err / 0 warn |
| 478 | clear | medium | diagonal | 106207 | 2 | 16/29 | 26 | [900, 1400, 1800] | WON 16/26 score 2006 | fair | 0 err / 0 warn |

Level 478 rejected attempts: #1 seed 1478 too_hard_27_of_29
| 479 | balloons | hard | stripes | 106208 | 2 | 8/22 | 12 | [550, 900, 1150] | WON 8/12 score 1263 | fair | 0 err / 0 warn |

Level 479 rejected attempts: #1 seed 1479 trivial_3_shots
| 480 | boss | boss | clusters | 839312 | 10 (fallback) | 30/40 | 41 | [1050, 1600, 2050] | WON 30/41 score 2286 | fair | 0 err / 0 warn |

Level 480 rejected attempts: #1 seed 1480 too_hard_25_of_33; #2 seed 106209 bot_fail_shots_out; #3 seed 210938 bot_fail_shots_out; #4 seed 315667 too_hard_36_of_40; #5 seed 420396 too_hard_32_of_33; #6 seed 525125 too_hard_33_of_40; #7 seed 629854 bot_fail_shots_out; #8 seed 734583 too_hard_35_of_39; #9 seed 839312 too_hard_30_of_40; #10 seed 944041 too_hard_39_of_40
| 481 | clear | easy | blocks | 106210 | 2 | 15/25 | 27 | [900, 1400, 1800] | WON 15/27 score 2017 | fair | 0 err / 0 warn |

Level 481 rejected attempts: #1 seed 1481 bot_fail_shots_out
| 482 | clear | medium | blocks | 106211 | 2 | 14/28 | 23 | [800, 1250, 1650] | WON 14/23 score 1812 | fair | 0 err / 0 warn |

Level 482 rejected attempts: #1 seed 1482 bot_fail_shots_out
| 483 | rescue | medium | columns | 106212 | 2 | 13/20 | 21 | [550, 850, 1100] | WON 13/21 score 1213 | fair | 0 err / 0 warn |

Level 483 rejected attempts: #1 seed 1483 bot_fail_shots_out
| 484 | clear | medium | clusters | 1484 | 1 | 17/29 | 28 | [950, 1450, 1850] | WON 17/28 score 2058 | fair | 0 err / 0 warn |
| 485 | balloons | hard | clusters | 210943 | 3 | 7/18 | 11 | [550, 850, 1100] | WON 7/11 score 1232 | fair | 0 err / 0 warn |

Level 485 rejected attempts: #1 seed 1485 too_hard_20_of_21; #2 seed 106214 too_hard_13_of_18
| 486 | clear | medium | diagonal | 1486 | 1 | 16/27 | 26 | [800, 1300, 1650] | WON 16/26 score 1830 | fair | 0 err / 0 warn |
| 487 | rescue | medium | blocks | 1487 | 1 | 9/20 | 15 | [500, 750, 1000] | WON 9/15 score 1085 | fair | 0 err / 0 warn |
| 488 | clear | medium | clusters | 210946 | 3 | 10/29 | 16 | [800, 1250, 1600] | WON 10/16 score 1785 | fair | 0 err / 1 warn |

Level 488 rejected attempts: #1 seed 1488 too_hard_28_of_29; #2 seed 106217 bot_fail_shots_out
| 489 | balloons | hard | diagonal | 1489 | 1 | 7/22 | 11 | [500, 750, 950] | WON 7/11 score 1056 | fair | 0 err / 0 warn |
| 490 | boss | boss | stripes | 944051 | 10 (fallback) | 27/40 | 37 | [950, 1450, 1850] | WON 27/37 score 2070 | fair | 0 err / 0 warn |

Level 490 rejected attempts: #1 seed 1490 too_hard_33_of_39; #2 seed 106219 too_hard_34_of_39; #3 seed 210948 bot_fail_shots_out; #4 seed 315677 bot_fail_shots_out; #5 seed 420406 bot_fail_shots_out; #6 seed 525135 bot_fail_shots_out; #7 seed 629864 too_hard_30_of_33; #8 seed 734593 bot_fail_shots_out; #9 seed 839322 bot_fail_shots_out; #10 seed 944051 too_hard_27_of_40
| 491 | clear | easy | stripes | 629865 | 7 | 7/26 | 13 | [600, 900, 1200] | WON 7/13 score 1311 | fair | 0 err / 0 warn |

Level 491 rejected attempts: #1 seed 1491 too_hard_19_of_26; #2 seed 106220 too_hard_17_of_26; #3 seed 210949 too_hard_25_of_25; #4 seed 315678 too_hard_25_of_26; #5 seed 420407 bot_fail_shots_out; #6 seed 525136 too_hard_19_of_26
| 492 | clear | medium | diagonal | 106221 | 2 | 16/29 | 26 | [800, 1250, 1600] | WON 16/26 score 1799 | fair | 0 err / 0 warn |

Level 492 rejected attempts: #1 seed 1492 too_hard_20_of_28
| 493 | rescue | medium | columns | 1493 | 1 | 9/22 | 15 | [650, 1050, 1350] | WON 9/15 score 1499 | fair | 0 err / 0 warn |
| 494 | clear | medium | blocks | 1494 | 1 | 14/27 | 23 | [900, 1450, 1850] | WON 14/23 score 2052 | fair | 0 err / 1 warn |
| 495 | balloons | hard | blocks | 1495 | 1 | 10/21 | 15 | [500, 800, 1000] | WON 10/15 score 1130 | fair | 0 err / 0 warn |
| 496 | clear | medium | clusters | 315683 | 4 | 13/28 | 21 | [750, 1150, 1500] | WON 13/21 score 1660 | fair | 0 err / 0 warn |

Level 496 rejected attempts: #1 seed 1496 bot_fail_shots_out; #2 seed 106225 too_hard_19_of_29; #3 seed 210954 bot_fail_shots_out
| 497 | rescue | medium | clusters | 106226 | 2 | 10/22 | 16 | [550, 900, 1150] | WON 10/16 score 1273 | fair | 0 err / 0 warn |

Level 497 rejected attempts: #1 seed 1497 too_hard_14_of_21
| 498 | clear | medium | columns | 1498 | 1 | 10/29 | 16 | [650, 1050, 1350] | WON 10/16 score 1487 | fair | 0 err / 0 warn |
| 499 | balloons | hard | clusters | 1499 | 1 | 9/22 | 14 | [500, 800, 1050] | WON 9/14 score 1145 | fair | 0 err / 0 warn |
| 500 | boss | boss | stripes | 944061 | 10 (fallback) | 27/39 | 37 | [950, 1500, 1950] | WON 27/37 score 2150 | fair | 0 err / 0 warn |

Level 500 rejected attempts: #1 seed 1500 bot_fail_shots_out; #2 seed 106229 too_hard_30_of_40; #3 seed 210958 too_hard_37_of_40; #4 seed 315687 bot_fail_shots_out; #5 seed 420416 too_hard_38_of_39; #6 seed 525145 bot_fail_shots_out; #7 seed 629874 too_hard_34_of_40; #8 seed 734603 bot_fail_shots_out; #9 seed 839332 too_hard_33_of_33; #10 seed 944061 too_hard_27_of_39
