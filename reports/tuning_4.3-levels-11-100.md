# Tuning report 4.3 levels 11-100

Generate -> validate -> booster-free bot -> 4.2 shot/star recommendation -> verification replay. Bot-playtest only; human playtest pending.

90 levels shipped, 152 candidate attempts, 62 rejected (trivial bot win 38, too hard for wave 19, bot fail 5), 0 fallbacks. Every shipped level verified won booster-free at its tuned allowance with 0 validator errors.

| Level | Goal | Wave | Pattern | Seed | Attempts | Bot | Tuned shots | Stars | Verify | Flag | Validator |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 11 | clear | easy | clusters | 1011 | 1 | 4/27 | 8 | [500, 750, 1000] | WON 4/8 score 1106 | fair | 0 err / 1 warn |
| 12 | clear | medium | rings | 1012 | 1 | 10/26 | 16 | [600, 950, 1200] | WON 10/16 score 1331 | fair | 0 err / 0 warn |
| 13 | rescue | medium | blocks | 105742 | 2 | 5/23 | 8 | [450, 700, 900] | WON 5/8 score 981 | fair | 0 err / 0 warn |

Level 13 rejected attempts: #1 seed 1013 trivial_3_shots
| 14 | clear | medium | rings | 1014 | 1 | 15/29 | 24 | [800, 1250, 1600] | WON 15/24 score 1796 | fair | 0 err / 0 warn |
| 15 | balloons | hard | rings | 210473 | 3 | 5/24 | 8 | [500, 750, 950] | WON 5/8 score 1063 | fair | 0 err / 0 warn |

Level 15 rejected attempts: #1 seed 1015 trivial_3_shots; #2 seed 105744 trivial_1_shots
| 16 | clear | medium | diagonal | 1016 | 1 | 10/26 | 16 | [600, 900, 1150] | WON 10/16 score 1284 | fair | 0 err / 0 warn |
| 17 | rescue | medium | diagonal | 629391 | 7 | 5/21 | 8 | [450, 700, 850] | WON 5/8 score 970 | fair | 0 err / 0 warn |

Level 17 rejected attempts: #1 seed 1017 trivial_3_shots; #2 seed 105746 trivial_3_shots; #3 seed 210475 trivial_3_shots; #4 seed 315204 trivial_3_shots; #5 seed 419933 trivial_2_shots; #6 seed 524662 trivial_3_shots
| 18 | clear | medium | columns | 1018 | 1 | 10/28 | 16 | [700, 1100, 1400] | WON 10/16 score 1565 | fair | 0 err / 0 warn |
| 19 | balloons | hard | clusters | 419935 | 5 | 5/24 | 8 | [550, 850, 1100] | WON 5/8 score 1208 | fair | 0 err / 0 warn |

Level 19 rejected attempts: #1 seed 1019 trivial_2_shots; #2 seed 105748 trivial_2_shots; #3 seed 210477 trivial_3_shots; #4 seed 315206 trivial_3_shots
| 20 | boss | boss | diagonal | 105749 | 2 | 8/36 | 11 | [550, 800, 1050] | WON 8/11 score 1177 | fair | 0 err / 0 warn |

Level 20 rejected attempts: #1 seed 1020 trivial_7_shots
| 21 | clear | easy | clusters | 105750 | 2 | 10/27 | 18 | [750, 1150, 1500] | WON 10/18 score 1678 | fair | 0 err / 1 warn |

Level 21 rejected attempts: #1 seed 1021 bot_fail_shots_out
| 22 | clear | medium | diagonal | 1022 | 1 | 7/29 | 12 | [600, 950, 1200] | WON 7/12 score 1341 | fair | 0 err / 0 warn |
| 23 | rescue | medium | stripes | 1023 | 1 | 6/23 | 10 | [500, 800, 1000] | WON 6/10 score 1113 | fair | 0 err / 0 warn |
| 24 | clear | medium | rings | 1024 | 1 | 18/29 | 29 | [850, 1350, 1750] | WON 18/29 score 1924 | fair | 0 err / 0 warn |
| 25 | balloons | hard | rings | 1025 | 1 | 5/24 | 8 | [450, 700, 900] | WON 5/8 score 995 | fair | 0 err / 0 warn |
| 26 | clear | medium | diagonal | 1026 | 1 | 6/26 | 10 | [500, 800, 1000] | WON 6/10 score 1131 | fair | 0 err / 0 warn |
| 27 | rescue | medium | columns | 1027 | 1 | 8/24 | 13 | [700, 1050, 1350] | WON 8/13 score 1527 | fair | 0 err / 1 warn |
| 28 | clear | medium | stripes | 1028 | 1 | 5/28 | 8 | [500, 750, 950] | WON 5/8 score 1056 | fair | 0 err / 1 warn |
| 29 | balloons | hard | stripes | 1029 | 1 | 6/24 | 9 | [400, 600, 800] | WON 6/9 score 876 | fair | 0 err / 0 warn |
| 30 | boss | boss | rings | 1030 | 1 | 9/30 | 13 | [500, 800, 1000] | WON 9/13 score 1114 | fair | 0 err / 0 warn |
| 31 | clear | easy | clusters | 105760 | 2 | 8/27 | 15 | [650, 1050, 1350] | WON 8/15 score 1493 | fair | 0 err / 1 warn |

Level 31 rejected attempts: #1 seed 1031 too_hard_25_of_28
| 32 | clear | medium | rings | 1032 | 1 | 15/29 | 24 | [750, 1200, 1550] | WON 15/24 score 1705 | fair | 0 err / 0 warn |
| 33 | rescue | medium | stripes | 1033 | 1 | 13/24 | 21 | [600, 950, 1200] | WON 13/21 score 1341 | fair | 0 err / 0 warn |
| 34 | clear | medium | diagonal | 1034 | 1 | 9/29 | 15 | [600, 950, 1250] | WON 9/15 score 1370 | fair | 0 err / 0 warn |
| 35 | balloons | hard | diagonal | 1035 | 1 | 12/24 | 18 | [650, 1000, 1300] | WON 12/18 score 1423 | fair | 0 err / 0 warn |
| 36 | clear | medium | clusters | 1036 | 1 | 8/29 | 13 | [600, 950, 1200] | WON 8/13 score 1358 | fair | 0 err / 0 warn |
| 37 | rescue | medium | diagonal | 1037 | 1 | 9/22 | 15 | [500, 800, 1050] | WON 9/15 score 1161 | fair | 0 err / 0 warn |
| 38 | clear | medium | rings | 105767 | 2 | 15/29 | 24 | [750, 1200, 1550] | WON 15/24 score 1714 | fair | 0 err / 0 warn |

Level 38 rejected attempts: #1 seed 1038 too_hard_27_of_29
| 39 | balloons | hard | blocks | 1039 | 1 | 15/24 | 22 | [650, 950, 1250] | WON 15/22 score 1391 | fair | 0 err / 0 warn |
| 40 | boss | boss | rings | 1040 | 1 | 19/36 | 26 | [750, 1150, 1500] | WON 19/26 score 1654 | fair | 0 err / 0 warn |
| 41 | clear | easy | clusters | 1041 | 1 | 13/28 | 24 | [800, 1300, 1650] | WON 13/24 score 1826 | fair | 0 err / 0 warn |
| 42 | clear | medium | stripes | 105771 | 2 | 5/29 | 8 | [500, 800, 1000] | WON 5/8 score 1130 | fair | 0 err / 1 warn |

Level 42 rejected attempts: #1 seed 1042 trivial_3_shots
| 43 | rescue | medium | rings | 105772 | 2 | 8/24 | 13 | [550, 850, 1100] | WON 8/13 score 1234 | fair | 0 err / 0 warn |

Level 43 rejected attempts: #1 seed 1043 trivial_3_shots
| 44 | clear | medium | diagonal | 105773 | 2 | 12/29 | 20 | [750, 1200, 1550] | WON 12/20 score 1700 | fair | 0 err / 0 warn |

Level 44 rejected attempts: #1 seed 1044 too_hard_20_of_29
| 45 | balloons | hard | clusters | 105774 | 2 | 8/24 | 12 | [550, 850, 1100] | WON 8/12 score 1226 | fair | 0 err / 0 warn |

Level 45 rejected attempts: #1 seed 1045 trivial_4_shots
| 46 | clear | medium | rings | 1046 | 1 | 12/26 | 20 | [700, 1100, 1400] | WON 12/20 score 1559 | fair | 0 err / 0 warn |
| 47 | rescue | medium | blocks | 1047 | 1 | 5/23 | 8 | [250, 400, 550] | WON 5/8 score 600 | fair | 0 err / 0 warn |
| 48 | clear | medium | clusters | 1048 | 1 | 11/29 | 18 | [700, 1100, 1400] | WON 11/18 score 1565 | fair | 0 err / 0 warn |
| 49 | balloons | hard | diagonal | 105778 | 2 | 6/23 | 9 | [550, 850, 1050] | WON 6/9 score 1190 | fair | 0 err / 0 warn |

Level 49 rejected attempts: #1 seed 1049 trivial_4_shots
| 50 | boss | boss | blocks | 1050 | 1 | 11/35 | 15 | [800, 1250, 1600] | WON 11/15 score 1781 | fair | 0 err / 1 warn |
| 51 | clear | easy | blocks | 105780 | 2 | 11/26 | 20 | [850, 1350, 1750] | WON 11/20 score 1935 | fair | 0 err / 1 warn |

Level 51 rejected attempts: #1 seed 1051 too_hard_18_of_27
| 52 | clear | medium | columns | 1052 | 1 | 7/27 | 12 | [600, 950, 1250] | WON 7/12 score 1364 | fair | 0 err / 0 warn |
| 53 | rescue | medium | diagonal | 105782 | 2 | 5/21 | 8 | [450, 650, 850] | WON 5/8 score 958 | fair | 0 err / 0 warn |

Level 53 rejected attempts: #1 seed 1053 trivial_1_shots
| 54 | clear | medium | blocks | 1054 | 1 | 16/27 | 26 | [900, 1400, 1800] | WON 16/26 score 2016 | fair | 0 err / 0 warn |
| 55 | balloons | hard | columns | 1055 | 1 | 6/21 | 9 | [550, 850, 1100] | WON 6/9 score 1211 | fair | 0 err / 0 warn |
| 56 | clear | medium | columns | 1056 | 1 | 8/24 | 13 | [600, 950, 1200] | WON 8/13 score 1346 | fair | 0 err / 0 warn |
| 57 | rescue | medium | blocks | 1057 | 1 | 4/22 | 7 | [300, 500, 650] | WON 4/7 score 707 | fair | 0 err / 0 warn |
| 58 | clear | medium | clusters | 105787 | 2 | 10/27 | 16 | [700, 1100, 1450] | WON 10/16 score 1600 | fair | 0 err / 0 warn |

Level 58 rejected attempts: #1 seed 1058 too_hard_20_of_24
| 59 | balloons | hard | stripes | 210517 | 3 | 9/21 | 14 | [500, 800, 1050] | WON 9/14 score 1166 | fair | 0 err / 0 warn |

Level 59 rejected attempts: #1 seed 1059 too_hard_14_of_21; #2 seed 105788 trivial_1_shots
| 60 | boss | boss | diagonal | 1060 | 1 | 12/28 | 17 | [500, 800, 1050] | WON 12/17 score 1139 | fair | 0 err / 0 warn |
| 61 | clear | easy | columns | 1061 | 1 | 7/27 | 13 | [600, 900, 1200] | WON 7/13 score 1310 | fair | 0 err / 0 warn |
| 62 | clear | medium | stripes | 419978 | 5 | 6/27 | 10 | [600, 900, 1150] | WON 6/10 score 1289 | fair | 0 err / 1 warn |

Level 62 rejected attempts: #1 seed 1062 too_hard_24_of_25; #2 seed 105791 too_hard_17_of_26; #3 seed 210520 too_hard_18_of_27; #4 seed 315249 too_hard_27_of_27
| 63 | rescue | medium | diagonal | 105792 | 2 | 5/22 | 8 | [400, 600, 750] | WON 5/8 score 835 | fair | 0 err / 0 warn |

Level 63 rejected attempts: #1 seed 8982 trivial_2_shots
| 64 | clear | medium | blocks | 1064 | 1 | 13/27 | 21 | [950, 1500, 1900] | WON 13/21 score 2126 | fair | 0 err / 1 warn |
| 65 | balloons | hard | rings | 1065 | 1 | 12/21 | 18 | [600, 950, 1250] | WON 12/18 score 1386 | fair | 0 err / 0 warn |
| 66 | clear | medium | blocks | 1066 | 1 | 14/24 | 23 | [950, 1500, 1900] | WON 14/23 score 2110 | fair | 0 err / 1 warn |
| 67 | rescue | medium | columns | 1067 | 1 | 6/22 | 10 | [600, 950, 1200] | WON 6/10 score 1361 | fair | 0 err / 1 warn |
| 68 | clear | medium | diagonal | 1068 | 1 | 6/27 | 10 | [600, 950, 1250] | WON 6/10 score 1363 | fair | 0 err / 1 warn |
| 69 | balloons | hard | blocks | 1069 | 1 | 11/21 | 16 | [500, 800, 1000] | WON 11/16 score 1125 | fair | 0 err / 0 warn |
| 70 | boss | boss | columns | 1070 | 1 | 16/28 | 22 | [650, 1050, 1350] | WON 16/22 score 1482 | fair | 0 err / 0 warn |
| 71 | clear | easy | clusters | 1071 | 1 | 9/27 | 17 | [750, 1150, 1450] | WON 9/17 score 1624 | fair | 0 err / 1 warn |
| 72 | clear | medium | rings | 1072 | 1 | 16/27 | 26 | [850, 1350, 1750] | WON 16/26 score 1927 | fair | 0 err / 0 warn |
| 73 | rescue | medium | blocks | 1073 | 1 | 4/22 | 7 | [300, 450, 550] | WON 4/7 score 618 | fair | 0 err / 0 warn |
| 74 | clear | medium | diagonal | 105803 | 2 | 13/27 | 21 | [800, 1250, 1600] | WON 13/21 score 1756 | fair | 0 err / 0 warn |

Level 74 rejected attempts: #1 seed 1074 bot_fail_shots_out
| 75 | balloons | hard | clusters | 1075 | 1 | 6/21 | 9 | [350, 550, 700] | WON 6/9 score 786 | fair | 0 err / 0 warn |
| 76 | clear | medium | diagonal | 1076 | 1 | 15/27 | 24 | [800, 1300, 1650] | WON 15/24 score 1827 | fair | 0 err / 0 warn |
| 77 | rescue | medium | rings | 105806 | 2 | 12/19 | 20 | [600, 950, 1200] | WON 12/20 score 1360 | fair | 0 err / 0 warn |

Level 77 rejected attempts: #1 seed 1077 trivial_2_shots
| 78 | clear | medium | columns | 1078 | 1 | 10/27 | 16 | [650, 1000, 1300] | WON 10/16 score 1450 | fair | 0 err / 0 warn |
| 79 | balloons | hard | rings | 210537 | 3 | 10/21 | 15 | [500, 750, 1000] | WON 10/15 score 1107 | fair | 0 err / 0 warn |

Level 79 rejected attempts: #1 seed 1079 trivial_2_shots; #2 seed 105808 trivial_3_shots
| 80 | boss | boss | diagonal | 1080 | 1 | 11/28 | 15 | [550, 850, 1100] | WON 11/15 score 1239 | fair | 0 err / 0 warn |
| 81 | clear | easy | clusters | 1081 | 1 | 8/27 | 15 | [650, 1050, 1350] | WON 8/15 score 1493 | fair | 0 err / 1 warn |
| 82 | clear | medium | columns | 105811 | 2 | 15/25 | 24 | [800, 1300, 1650] | WON 15/24 score 1829 | fair | 0 err / 0 warn |

Level 82 rejected attempts: #1 seed 1082 too_hard_19_of_27
| 83 | rescue | medium | clusters | 210541 | 3 | 6/22 | 10 | [550, 850, 1100] | WON 6/10 score 1213 | fair | 0 err / 0 warn |

Level 83 rejected attempts: #1 seed 1083 trivial_2_shots; #2 seed 105812 too_hard_22_of_22
| 84 | clear | medium | diagonal | 210542 | 3 | 8/27 | 13 | [650, 1000, 1250] | WON 8/13 score 1398 | fair | 0 err / 0 warn |

Level 84 rejected attempts: #1 seed 1084 trivial_4_shots; #2 seed 105813 trivial_3_shots
| 85 | balloons | hard | stripes | 210543 | 3 | 8/21 | 12 | [450, 700, 900] | WON 8/12 score 1013 | fair | 0 err / 0 warn |

Level 85 rejected attempts: #1 seed 1085 trivial_3_shots; #2 seed 105814 trivial_3_shots
| 86 | clear | medium | blocks | 1086 | 1 | 14/27 | 23 | [1000, 1550, 2000] | WON 14/23 score 2242 | fair | 0 err / 1 warn |
| 87 | rescue | medium | columns | 1087 | 1 | 4/22 | 7 | [400, 650, 800] | WON 4/7 score 894 | fair | 0 err / 0 warn |
| 88 | clear | medium | diagonal | 105817 | 2 | 11/25 | 18 | [700, 1050, 1350] | WON 11/18 score 1516 | fair | 0 err / 0 warn |

Level 88 rejected attempts: #1 seed 1088 too_hard_20_of_24
| 89 | balloons | hard | stripes | 629463 | 7 | 7/21 | 11 | [750, 1150, 1450] | WON 7/11 score 1620 | fair | 0 err / 1 warn |

Level 89 rejected attempts: #1 seed 1089 too_hard_14_of_21; #2 seed 105818 trivial_3_shots; #3 seed 210547 trivial_4_shots; #4 seed 315276 trivial_2_shots; #5 seed 420005 trivial_2_shots; #6 seed 524734 trivial_3_shots
| 90 | boss | boss | diagonal | 1090 | 1 | 13/33 | 18 | [650, 1000, 1250] | WON 13/18 score 1404 | fair | 0 err / 0 warn |
| 91 | clear | easy | diagonal | 1091 | 1 | 10/27 | 18 | [700, 1100, 1450] | WON 10/18 score 1599 | fair | 0 err / 0 warn |
| 92 | clear | medium | clusters | 210550 | 3 | 10/27 | 16 | [700, 1050, 1350] | WON 10/16 score 1507 | fair | 0 err / 0 warn |

Level 92 rejected attempts: #1 seed 1092 too_hard_23_of_27; #2 seed 105821 trivial_4_shots
| 93 | rescue | medium | blocks | 1093 | 1 | 7/22 | 12 | [600, 950, 1250] | WON 7/12 score 1366 | fair | 0 err / 0 warn |
| 94 | clear | medium | clusters | 524739 | 6 | 10/27 | 16 | [800, 1200, 1550] | WON 10/16 score 1741 | fair | 0 err / 1 warn |

Level 94 rejected attempts: #1 seed 1094 bot_fail_shots_out; #2 seed 105823 bot_fail_shots_out; #3 seed 210552 trivial_4_shots; #4 seed 315281 too_hard_23_of_27; #5 seed 420010 too_hard_22_of_25
| 95 | balloons | hard | blocks | 105824 | 2 | 13/21 | 19 | [600, 950, 1250] | WON 13/19 score 1380 | fair | 0 err / 0 warn |

Level 95 rejected attempts: #1 seed 1095 bot_fail_shots_out
| 96 | clear | medium | clusters | 105825 | 2 | 8/27 | 13 | [600, 950, 1250] | WON 8/13 score 1370 | fair | 0 err / 0 warn |

Level 96 rejected attempts: #1 seed 1096 trivial_3_shots
| 97 | rescue | medium | stripes | 1097 | 1 | 4/22 | 7 | [550, 850, 1100] | WON 4/7 score 1204 | fair | 0 err / 1 warn |
| 98 | clear | medium | stripes | 1098 | 1 | 10/27 | 16 | [700, 1050, 1400] | WON 10/16 score 1530 | fair | 0 err / 0 warn |
| 99 | balloons | hard | blocks | 315286 | 4 | 9/21 | 14 | [750, 1150, 1450] | WON 9/14 score 1636 | fair | 0 err / 0 warn |

Level 99 rejected attempts: #1 seed 1099 too_hard_16_of_21; #2 seed 105828 too_hard_14_of_21; #3 seed 210557 trivial_3_shots
| 100 | boss | boss | rings | 1100 | 1 | 20/34 | 27 | [750, 1200, 1500] | WON 20/27 score 1687 | fair | 0 err / 0 warn |
