# Tuning report 4.4-levels-401-450

Generate -> validate -> booster-free bot -> 4.2 shot/star recommendation -> verification replay. Bot-playtest only; human playtest pending.

| Level | Goal | Wave | Pattern | Seed | Attempts | Bot | Tuned shots | Stars | Verify | Flag | Validator |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 401 | clear | easy | columns | 1401 | 1 | 15/28 | 27 | [850, 1300, 1700] | WON 15/27 score 1875 | fair | 0 err / 0 warn |
| 402 | clear | medium | diagonal | 1402 | 1 | 8/27 | 13 | [650, 1000, 1250] | WON 8/13 score 1409 | fair | 0 err / 0 warn |
| 403 | rescue | medium | diagonal | 1403 | 1 | 6/23 | 10 | [400, 600, 750] | WON 6/10 score 842 | fair | 0 err / 0 warn |
| 404 | clear | medium | clusters | 1404 | 1 | 14/27 | 23 | [750, 1200, 1550] | WON 14/23 score 1697 | fair | 0 err / 0 warn |
| 405 | balloons | hard | columns | 106134 | 2 | 14/23 | 21 | [750, 1150, 1450] | WON 14/21 score 1631 | fair | 0 err / 0 warn |

Level 405 rejected attempts: #1 seed 1405 bot_fail_shots_out
| 406 | clear | medium | stripes | 420322 | 5 | 16/29 | 26 | [850, 1300, 1650] | WON 16/26 score 1846 | fair | 0 err / 0 warn |

Level 406 rejected attempts: #1 seed 1406 too_hard_26_of_29; #2 seed 106135 too_hard_19_of_28; #3 seed 210864 bot_fail_shots_out; #4 seed 315593 too_hard_19_of_29
| 407 | rescue | medium | rings | 1407 | 1 | 4/24 | 7 | [300, 450, 600] | WON 4/7 score 657 | fair | 0 err / 0 warn |
| 408 | clear | medium | clusters | 1408 | 1 | 13/27 | 21 | [800, 1200, 1550] | WON 13/21 score 1743 | fair | 0 err / 0 warn |
| 409 | balloons | hard | stripes | 1409 | 1 | 8/24 | 12 | [600, 900, 1150] | WON 8/12 score 1293 | fair | 0 err / 0 warn |
| 410 | boss | boss | stripes | 1410 | 1 | 24/39 | 33 | [900, 1350, 1750] | WON 24/33 score 1959 | fair | 0 err / 1 warn |
| 411 | clear | easy | blocks | 106140 | 2 | 15/27 | 27 | [900, 1400, 1800] | WON 15/27 score 2004 | fair | 0 err / 0 warn |

Level 411 rejected attempts: #1 seed 1411 too_hard_25_of_26
| 412 | clear | medium | stripes | 106141 | 2 | 9/28 | 15 | [700, 1050, 1350] | WON 9/15 score 1518 | fair | 0 err / 0 warn |

Level 412 rejected attempts: #1 seed 1412 too_hard_22_of_29
| 413 | rescue | medium | stripes | 1413 | 1 | 7/22 | 12 | [550, 850, 1100] | WON 7/12 score 1210 | fair | 0 err / 0 warn |
| 414 | clear | medium | columns | 1414 | 1 | 16/29 | 26 | [850, 1350, 1750] | WON 16/26 score 1939 | fair | 0 err / 0 warn |
| 415 | balloons | hard | columns | 106144 | 2 | 10/20 | 15 | [500, 750, 1000] | WON 10/15 score 1106 | fair | 0 err / 0 warn |

Level 415 rejected attempts: #1 seed 1415 too_hard_15_of_23
| 416 | clear | medium | columns | 1416 | 1 | 10/29 | 16 | [650, 1000, 1300] | WON 10/16 score 1459 | fair | 0 err / 0 warn |
| 417 | rescue | medium | columns | 1417 | 1 | 9/24 | 15 | [400, 650, 850] | WON 9/15 score 940 | fair | 0 err / 0 warn |
| 418 | clear | medium | columns | 210876 | 3 | 10/28 | 16 | [700, 1050, 1350] | WON 10/16 score 1500 | fair | 0 err / 0 warn |

Level 418 rejected attempts: #1 seed 1418 bot_fail_shots_out; #2 seed 106147 too_hard_19_of_29
| 419 | balloons | hard | diagonal | 106148 | 2 | 9/24 | 14 | [600, 900, 1150] | WON 9/14 score 1287 | fair | 0 err / 0 warn |

Level 419 rejected attempts: #1 seed 1419 too_hard_19_of_24
| 420 | boss | boss | clusters | 210878 | 10 (fallback) | 27/39 | 37 | [900, 1450, 1850] | WON 27/37 score 2040 | fair | 0 err / 0 warn |

Level 420 rejected attempts: #1 seed 1420 bot_fail_shots_out; #2 seed 106149 too_hard_31_of_40; #3 seed 210878 too_hard_27_of_39; #4 seed 315607 bot_fail_shots_out; #5 seed 420336 too_hard_39_of_40; #6 seed 525065 too_hard_39_of_40; #7 seed 629794 bot_fail_shots_out; #8 seed 734523 too_hard_30_of_40; #9 seed 839252 too_hard_40_of_40; #10 seed 943981 bot_fail_shots_out
| 421 | clear | easy | clusters | 1421 | 1 | 15/27 | 27 | [850, 1350, 1700] | WON 15/27 score 1898 | fair | 0 err / 0 warn |
| 422 | clear | medium | stripes | 1422 | 1 | 15/29 | 24 | [850, 1300, 1650] | WON 15/24 score 1854 | fair | 0 err / 0 warn |
| 423 | rescue | medium | diagonal | 1423 | 1 | 7/22 | 12 | [600, 950, 1200] | WON 7/12 score 1344 | fair | 0 err / 0 warn |
| 424 | clear | medium | columns | 1424 | 1 | 15/27 | 24 | [750, 1200, 1550] | WON 15/24 score 1712 | fair | 0 err / 0 warn |
| 425 | balloons | hard | columns | 1425 | 1 | 7/24 | 11 | [450, 700, 900] | WON 7/11 score 1008 | fair | 0 err / 0 warn |
| 426 | clear | medium | diagonal | 1426 | 1 | 12/27 | 20 | [700, 1100, 1400] | WON 12/20 score 1566 | fair | 0 err / 0 warn |
| 427 | rescue | medium | columns | 1427 | 1 | 13/22 | 21 | [650, 1050, 1350] | WON 13/21 score 1479 | fair | 0 err / 0 warn |
| 428 | clear | medium | stripes | 1428 | 1 | 14/28 | 23 | [800, 1250, 1600] | WON 14/23 score 1752 | fair | 0 err / 0 warn |
| 429 | balloons | hard | stripes | 106158 | 2 | 10/23 | 15 | [600, 950, 1250] | WON 10/15 score 1370 | fair | 0 err / 0 warn |

Level 429 rejected attempts: #1 seed 1429 too_hard_15_of_23
| 430 | boss | boss | columns | 210888 | 10 (fallback) | 30/40 | 41 | [1000, 1550, 2000] | WON 30/41 score 2222 | fair | 0 err / 0 warn |

Level 430 rejected attempts: #1 seed 1430 too_hard_38_of_39; #2 seed 106159 bot_fail_shots_out; #3 seed 210888 too_hard_30_of_40; #4 seed 315617 too_hard_40_of_40; #5 seed 420346 too_hard_25_of_33; #6 seed 525075 bot_fail_shots_out; #7 seed 629804 too_hard_37_of_40; #8 seed 734533 bot_fail_shots_out; #9 seed 839262 too_hard_31_of_40; #10 seed 943991 bot_fail_shots_out
| 431 | clear | easy | stripes | 1431 | 1 | 17/27 | 31 | [950, 1500, 1900] | WON 17/31 score 2116 | fair | 0 err / 0 warn |
| 432 | clear | medium | columns | 315619 | 4 | 17/29 | 28 | [850, 1350, 1700] | WON 17/28 score 1901 | fair | 0 err / 0 warn |

Level 432 rejected attempts: #1 seed 1432 too_hard_21_of_28; #2 seed 106161 bot_fail_shots_out; #3 seed 210890 bot_fail_shots_out
| 433 | rescue | medium | diagonal | 1433 | 1 | 8/23 | 13 | [600, 950, 1200] | WON 8/13 score 1329 | fair | 0 err / 0 warn |
| 434 | clear | medium | diagonal | 1434 | 1 | 16/29 | 26 | [850, 1300, 1700] | WON 16/26 score 1885 | fair | 0 err / 0 warn |
| 435 | balloons | hard | columns | 1435 | 1 | 10/23 | 15 | [650, 1000, 1300] | WON 10/15 score 1459 | fair | 0 err / 0 warn |
| 436 | clear | medium | columns | 420352 | 5 | 16/27 | 26 | [850, 1350, 1750] | WON 16/26 score 1921 | fair | 0 err / 0 warn |

Level 436 rejected attempts: #1 seed 1436 too_hard_24_of_29; #2 seed 106165 too_hard_22_of_29; #3 seed 210894 bot_fail_shots_out; #4 seed 315623 too_hard_20_of_28
| 437 | rescue | medium | clusters | 1437 | 1 | 11/23 | 18 | [650, 1000, 1250] | WON 11/18 score 1415 | fair | 0 err / 0 warn |
| 438 | clear | medium | diagonal | 1438 | 1 | 6/27 | 10 | [550, 850, 1100] | WON 6/10 score 1209 | fair | 0 err / 0 warn |
| 439 | balloons | hard | diagonal | 1439 | 1 | 12/24 | 18 | [700, 1050, 1350] | WON 12/18 score 1505 | fair | 0 err / 0 warn |
| 440 | boss | boss | diagonal | 1440 | 10 (fallback) | 27/40 | 37 | [950, 1500, 1950] | WON 27/37 score 2157 | fair | 0 err / 0 warn |

Level 440 rejected attempts: #1 seed 1440 too_hard_27_of_40; #2 seed 106169 bot_fail_shots_out; #3 seed 210898 bot_fail_shots_out; #4 seed 315627 bot_fail_shots_out; #5 seed 420356 bot_fail_shots_out; #6 seed 525085 too_hard_34_of_40; #7 seed 629814 bot_fail_shots_out; #8 seed 734543 too_hard_33_of_40; #9 seed 839272 too_hard_28_of_33; #10 seed 944001 too_hard_32_of_33
| 441 | clear | easy | stripes | 106170 | 2 | 15/28 | 27 | [900, 1350, 1750] | WON 15/27 score 1958 | fair | 0 err / 0 warn |

Level 441 rejected attempts: #1 seed 1441 too_hard_20_of_28
| 442 | clear | medium | clusters | 1442 | 1 | 16/29 | 26 | [900, 1400, 1800] | WON 16/26 score 1998 | fair | 0 err / 0 warn |
| 443 | rescue | medium | stripes | 1443 | 1 | 5/23 | 8 | [200, 350, 450] | WON 5/8 score 490 | fair | 0 err / 0 warn |
| 444 | clear | medium | stripes | 315631 | 4 | 9/27 | 15 | [600, 950, 1200] | WON 9/15 score 1355 | fair | 0 err / 0 warn |

Level 444 rejected attempts: #1 seed 1444 too_hard_20_of_27; #2 seed 106173 bot_fail_shots_out; #3 seed 210902 too_hard_22_of_28
| 445 | balloons | hard | blocks | 106174 | 2 | 9/20 | 14 | [400, 650, 800] | WON 9/14 score 902 | fair | 0 err / 0 warn |

Level 445 rejected attempts: #1 seed 1445 trivial_3_shots
| 446 | clear | medium | clusters | 106175 | 2 | 14/27 | 23 | [800, 1200, 1550] | WON 14/23 score 1730 | fair | 0 err / 0 warn |

Level 446 rejected attempts: #1 seed 1446 too_hard_20_of_28
| 447 | rescue | medium | clusters | 1447 | 1 | 9/23 | 15 | [500, 800, 1000] | WON 9/15 score 1124 | fair | 0 err / 0 warn |
| 448 | clear | medium | stripes | 1448 | 1 | 11/27 | 18 | [750, 1150, 1450] | WON 11/18 score 1616 | fair | 0 err / 0 warn |
| 449 | balloons | hard | blocks | 1449 | 1 | 13/23 | 19 | [550, 850, 1050] | WON 13/19 score 1190 | fair | 0 err / 0 warn |
| 450 | boss | boss | diagonal | 210908 | 10 (fallback) | 32/39 | 44 | [1000, 1550, 2000] | WON 32/44 score 2198 | fair | 0 err / 0 warn |

Level 450 rejected attempts: #1 seed 1450 bot_fail_shots_out; #2 seed 106179 bot_fail_shots_out; #3 seed 210908 too_hard_32_of_39; #4 seed 315637 too_hard_38_of_40; #5 seed 420366 bot_fail_shots_out; #6 seed 525095 bot_fail_shots_out; #7 seed 629824 too_hard_38_of_40; #8 seed 734553 bot_fail_shots_out; #9 seed 839282 too_hard_38_of_40; #10 seed 944011 too_hard_36_of_39
